#import "LlamaCppBridge.h"
#import <llama/llama.h>
#import <llama/ggml.h>
#import <llama/ggml-backend.h>
#include <vector>
#include <string>
#include <mutex>
#include <atomic>
#include <cmath>

static bool has_repeating_tail(const std::string &text) {
    if (text.size() < 96) {
        return false;
    }

    const size_t maxLen = std::min<size_t>(80, text.size() / 3);
    for (size_t len = 24; len <= maxLen; len += 4) {
        const size_t start = text.size() - (len * 3);
        if (text.compare(start, len, text, start + len, len) == 0 &&
            text.compare(start + len, len, text, start + (2 * len), len) == 0) {
            return true;
        }
    }

    return false;
}

static size_t stop_sequence_position(const std::string &text) {
    static const std::vector<std::string> stops = {
        "<|im_end|>",
        "<|endoftext|>",
        "<|im_start|>",
        "\nUser:",
        "\nuser:",
        "\nHuman:",
        "\nhuman:",
        "\nAssistant:",
        "\nassistant:",
        "\n用户:",
        "\n用户："
    };

    size_t best = std::string::npos;
    for (const std::string &stop : stops) {
        const size_t pos = text.find(stop);
        if (pos != std::string::npos && (best == std::string::npos || pos < best)) {
            best = pos;
        }
    }
    return best;
}

@interface LlamaCppBridge () {
    llama_model *_model;
    llama_context *_ctx;
    std::atomic_bool _isCancelled;
    std::mutex _generationMutex;
}
@end

@implementation LlamaCppBridge

- (nullable instancetype)initWithModelPath:(NSString *)modelPath
                             contextSize:(uint32_t)contextSize
                                   error:(NSError **)error {
    // Delegate to the parameterized initializer with iPhone 17 defaults.
    return [self initWithModelPath:modelPath
                       contextSize:contextSize
                           threads:6
                             batch:512
                    flashAttention:YES
                          useMetal:YES
                             error:error];
}

- (nullable instancetype)initWithModelPath:(NSString *)modelPath
                             contextSize:(uint32_t)contextSize
                                 threads:(int32_t)threads
                                   batch:(uint32_t)batch
                          flashAttention:(BOOL)flashAttention
                                useMetal:(BOOL)useMetal
                                   error:(NSError **)error {
    self = [super init];
    if (!self) return nil;

    // Initialize llama backend exactly once per process.
    // Calling llama_backend_free() from one bridge while another is active can
    // cause EXC_BAD_ACCESS in parallel local model sessions.
    static dispatch_once_t backendOnceToken;
    dispatch_once(&backendOnceToken, ^{
        llama_backend_init();
        llama_numa_init(GGML_NUMA_STRATEGY_DISABLED);
    });

    // Clamp params to safe ranges.
    uint32_t safeContext = contextSize;
    if (safeContext < 1024) safeContext = 1024;
    if (safeContext > 8192) safeContext = 8192;

    int32_t safeThreads = threads;
    if (safeThreads < 1) safeThreads = 1;
    if (safeThreads > 8) safeThreads = 8;

    uint32_t safeBatch = batch;
    if (safeBatch < 128) safeBatch = 128;
    if (safeBatch > 2048) safeBatch = 2048;
    // Batch must not exceed context.
    if (safeBatch > safeContext) safeBatch = safeContext;

    // Load model
    struct llama_model_params modelParams = llama_model_default_params();
    modelParams.n_gpu_layers = useMetal ? 999 : 0;

    _model = llama_model_load_from_file([modelPath UTF8String], modelParams);
    if (!_model) {
        if (error) {
            *error = [NSError errorWithDomain:@"LlamaCppBridge"
                                         code:1
                                     userInfo:@{NSLocalizedDescriptionKey: @"Kunde inte ladda modellen"}];
        }
        return nil;
    }

    // Create context
    struct llama_context_params ctxParams = llama_context_default_params();
    ctxParams.n_ctx = safeContext;
    ctxParams.n_batch = safeBatch;
    ctxParams.n_threads = safeThreads;
    ctxParams.n_threads_batch = safeThreads;
    ctxParams.flash_attn_type = flashAttention ? LLAMA_FLASH_ATTN_TYPE_ENABLED
                                                : LLAMA_FLASH_ATTN_TYPE_DISABLED;
    ctxParams.offload_kqv = useMetal;

    _ctx = llama_init_from_model(_model, ctxParams);
    if (!_ctx) {
        llama_model_free(_model);
        _model = NULL;
        if (error) {
            *error = [NSError errorWithDomain:@"LlamaCppBridge"
                                         code:2
                                     userInfo:@{NSLocalizedDescriptionKey: @"Kunde inte skapa kontext"}];
        }
        return nil;
    }

    _isCancelled.store(false);

    return self;
}

- (void)dealloc {
    // Ensure generation loop has fully left llama_decode/sample paths before
    // context/model are freed.
    std::lock_guard<std::mutex> lock(_generationMutex);

    if (_ctx) {
        llama_free(_ctx);
        _ctx = NULL;
    }
    if (_model) {
        llama_model_free(_model);
        _model = NULL;
    }
    // Intentionally do not call llama_backend_free() here.
    // Backend lifetime is process-wide and shared across model sessions.
}

- (NSString *)generateWithPrompt:(NSString *)prompt
                       maxTokens:(int)maxTokens
                    temperature:(float)temperature
                          topP:(float)topP
                     onToken:(nullable void (^)(NSString *token))onToken
                       error:(NSError **)error {
    // The callback can outlive this stack frame because we dispatch async to
    // the main queue. Copy it up-front so we never call a dangling stack block.
    void (^tokenCallback)(NSString *) = onToken ? [onToken copy] : nil;

    if (!_model || !_ctx) {
        if (error) {
            *error = [NSError errorWithDomain:@"LlamaCppBridge"
                                         code:3
                                     userInfo:@{NSLocalizedDescriptionKey: @"Modellen är inte laddad"}];
        }
        return @"";
    }
    
    // llama context is not thread-safe for parallel decode calls.
    // If another request is still generating on this bridge, fail fast.
    std::unique_lock<std::mutex> generationLock(_generationMutex, std::try_to_lock);
    if (!generationLock.owns_lock()) {
        if (error) {
            *error = [NSError errorWithDomain:@"LlamaCppBridge"
                                         code:8
                                     userInfo:@{NSLocalizedDescriptionKey: @"Modellen är upptagen med en annan generation. Försök igen om en sekund."}];
        }
        return @"";
    }

    _isCancelled.store(false);

    int safeMaxTokens = maxTokens;
    if (safeMaxTokens < 1) safeMaxTokens = 1;
    if (safeMaxTokens > 4096) safeMaxTokens = 4096;

    float safeTemperature = temperature;
    if (!std::isfinite(safeTemperature)) safeTemperature = 0.2f;
    if (safeTemperature < 0.0f) safeTemperature = 0.0f;
    if (safeTemperature > 2.0f) safeTemperature = 2.0f;

    float safeTopP = topP;
    if (!std::isfinite(safeTopP)) safeTopP = 0.9f;
    if (safeTopP < 0.05f) safeTopP = 0.05f;
    if (safeTopP > 1.0f) safeTopP = 1.0f;

    NSString *safePrompt = prompt;
    if (safePrompt.length == 0) {
        safePrompt = @" ";
    }

    // Each call is treated as an independent request.
    // Clear recurrent/KV memory so sequence positions always restart cleanly.
    llama_memory_t memory = llama_get_memory(_ctx);
    if (memory) {
        llama_memory_clear(memory, true);
    }
    
    const struct llama_vocab *vocab = llama_model_get_vocab(_model);

    // Tokenize prompt
    const int nPrompt = (int)[safePrompt lengthOfBytesUsingEncoding:NSUTF8StringEncoding];
    const int nMaxTokens = nPrompt + 8;
    std::vector<llama_token> promptTokens(nMaxTokens);

    const int nTokenCount = llama_tokenize(
        vocab,
        [safePrompt UTF8String],
        nPrompt,
        promptTokens.data(),
        nMaxTokens,
        true,  // add_special
        true   // parse_special
    );

    if (nTokenCount <= 0) {
        if (error) {
            *error = [NSError errorWithDomain:@"LlamaCppBridge"
                                         code:4
                                     userInfo:@{NSLocalizedDescriptionKey: @"Kunde inte tokenizera prompt"}];
        }
        return @"";
    }

    promptTokens.resize(nTokenCount);

    // Prevent context overflow (prompt + generation must fit KV cache).
    const int nCtx = (int)llama_n_ctx(_ctx);
    const int minHeadroom = 32;
    int maxPromptTokens = nCtx - minHeadroom;
    if (maxPromptTokens < 64) {
        maxPromptTokens = 64;
    }
    if ((int)promptTokens.size() > maxPromptTokens) {
        const int keep = maxPromptTokens;
        promptTokens = std::vector<llama_token>(promptTokens.end() - keep, promptTokens.end());
    }
    const int nPromptTokens = (int)promptTokens.size();
    int maxGenByContext = nCtx - nPromptTokens - minHeadroom;
    if (maxGenByContext < 1) {
        maxGenByContext = 1;
    }
    if (safeMaxTokens > maxGenByContext) {
        safeMaxTokens = maxGenByContext;
    }
    
    // Initialize sampler
    struct llama_sampler_chain_params samplerParams = llama_sampler_chain_default_params();
    struct llama_sampler *chain = llama_sampler_chain_init(samplerParams);
    if (!chain) {
        if (error) {
            *error = [NSError errorWithDomain:@"LlamaCppBridge"
                                         code:6
                                     userInfo:@{NSLocalizedDescriptionKey: @"Kunde inte initiera sampler-kedja"}];
        }
        return @"";
    }
    llama_sampler_chain_add(chain, llama_sampler_init_top_k(48));
    if (safeTemperature <= 0.01f) {
        // temp <= 0 may trigger asserts in some builds. Use greedy sampling instead.
        llama_sampler_chain_add(chain, llama_sampler_init_greedy());
    } else {
        llama_sampler_chain_add(chain, llama_sampler_init_temp(safeTemperature));
        llama_sampler_chain_add(chain, llama_sampler_init_top_p(safeTopP, 1));
        llama_sampler_chain_add(chain, llama_sampler_init_min_p(0.05f, 1));
        const int penaltyWindow = std::max(32, std::min(160, nCtx - 32));
        llama_sampler_chain_add(chain, llama_sampler_init_penalties(penaltyWindow, 1.12f, 0.05f, 0.05f));
        llama_sampler_chain_add(chain, llama_sampler_init_dist(42));
    }

    // Decode prompt in chunks so n_tokens never exceeds llama_n_batch(ctx).
    // Exceeding n_batch can trigger GGML_ASSERT -> ggml_abort.
    const int maxBatch = std::max(1, (int)llama_n_batch(_ctx));
    int promptOffset = 0;
    int lastPromptChunkSize = 1;
    while (promptOffset < nPromptTokens) {
        const int chunkSize = std::min(maxBatch, nPromptTokens - promptOffset);
        lastPromptChunkSize = chunkSize;

        std::vector<llama_pos> positions(chunkSize);
        for (int i = 0; i < chunkSize; i++) {
            positions[i] = (llama_pos)(promptOffset + i);
        }

        std::vector<int32_t> n_seq_ids(chunkSize, 1);
        std::vector<llama_seq_id> seq_id_0(chunkSize, 0);
        std::vector<llama_seq_id*> seq_ids(chunkSize);
        for (int i = 0; i < chunkSize; i++) {
            seq_ids[i] = &seq_id_0[i];
        }

        std::vector<int8_t> logits_arr(chunkSize, 0);
        const bool isLastChunk = (promptOffset + chunkSize) >= nPromptTokens;
        if (isLastChunk) {
            logits_arr[chunkSize - 1] = 1;
        }

        struct llama_batch batch = {
            /*n_tokens*/ chunkSize,
            /*token*/ promptTokens.data() + promptOffset,
            /*embd*/ nullptr,
            /*pos*/ positions.data(),
            /*n_seq_id*/ n_seq_ids.data(),
            /*seq_id*/ seq_ids.data(),
            /*logits*/ logits_arr.data(),
        };

        if (llama_decode(_ctx, batch) != 0) {
            llama_sampler_free(chain);
            if (error) {
                *error = [NSError errorWithDomain:@"LlamaCppBridge"
                                             code:5
                                         userInfo:@{NSLocalizedDescriptionKey: @"Evalueringsfel"}];
            }
            return @"Fel vid prompt-utvärdering";
        }

        promptOffset += chunkSize;
    }

    // Generate tokens
    NSMutableString *result = [NSMutableString string];
    std::string resultUTF8;
    int32_t nCur = nPromptTokens;
    llama_token previousToken = LLAMA_TOKEN_NULL;
    int repeatedTokenRun = 0;
    std::string pendingCallback;
    CFTimeInterval lastCallbackAt = CFAbsoluteTimeGetCurrent();

    auto flushCallback = [&](bool force) {
        if (!tokenCallback || pendingCallback.empty()) {
            return;
        }
        const CFTimeInterval now = CFAbsoluteTimeGetCurrent();
        const bool timeElapsed = (now - lastCallbackAt) >= 0.045; // ~22 FPS max callback rate
        const bool sizeReached = pendingCallback.size() >= 24;
        if (!force && !timeElapsed && !sizeReached) {
            return;
        }

        NSString *chunk = [[NSString alloc] initWithBytes:pendingCallback.data()
                                                   length:pendingCallback.size()
                                                 encoding:NSUTF8StringEncoding];
        pendingCallback.clear();
        lastCallbackAt = now;
        if (!chunk) {
            return;
        }

        dispatch_async(dispatch_get_main_queue(), ^{
            tokenCallback(chunk);
        });
    };

    for (int i = 0; i < safeMaxTokens; i++) {
        if (_isCancelled.load()) {
            break;
        }

        // Sample: first token uses prompt logits, rest use index 0
        int32_t logitIdx = (i == 0) ? (lastPromptChunkSize - 1) : 0;
        llama_token newToken = llama_sampler_sample(chain, _ctx, logitIdx);
        llama_sampler_accept(chain, newToken);

        // Check for EOS
        if (newToken == llama_vocab_eos(vocab) || llama_vocab_is_eog(vocab, newToken)) {
            break;
        }

        if (newToken == previousToken) {
            repeatedTokenRun += 1;
            if (repeatedTokenRun >= 24) {
                break;
            }
        } else {
            previousToken = newToken;
            repeatedTokenRun = 0;
        }

        // Decode token
        char buf[128];
        const int n = llama_token_to_piece(vocab, newToken, buf, sizeof(buf), 0, false);
        if (n > 0 && n < (int)sizeof(buf)) {
            @autoreleasepool {
                buf[n] = '\0';
                resultUTF8.append(buf, (size_t)n);
                const size_t stopPos = stop_sequence_position(resultUTF8);
                if (stopPos != std::string::npos) {
                    resultUTF8.erase(stopPos);
                    break;
                }
                if (has_repeating_tail(resultUTF8)) {
                    break;
                }
                NSString *tokenStr = [[NSString alloc] initWithBytes:buf length:(NSUInteger)n encoding:NSUTF8StringEncoding];
                if (!tokenStr) {
                    // Skip malformed token byte-sequences instead of crashing on appendString:nil.
                    continue;
                }
                [result appendString:tokenStr];

                pendingCallback.append(buf, (size_t)n);
                const char lastByte = buf[n - 1];
                const bool boundary = (lastByte == '\n' || lastByte == '.' || lastByte == '!' || lastByte == '?' || lastByte == ':');
                flushCallback(boundary);
            }
        }

        // Setup decode batch - write directly to avoid llama_batch_init issues
        llama_token tokens[1] = { newToken };
        llama_pos positions[1] = { (llama_pos)nCur };
        int32_t n_seq_ids[1] = { 1 };
        llama_seq_id seq_id_0[1] = { 0 };
        llama_seq_id *seq_ids[1] = { seq_id_0 };
        int8_t lgts[1] = { 1 };

        struct llama_batch genBatch = {
            /*n_tokens*/ 1,
            /*token*/ tokens,
            /*embd*/ nullptr,
            /*pos*/ positions,
            /*n_seq_id*/ n_seq_ids,
            /*seq_id*/ seq_ids,
            /*logits*/ lgts,
        };

        if (llama_decode(_ctx, genBatch) != 0) {
            break;
        }

        nCur++;
    }

    flushCallback(true);
    llama_sampler_free(chain);
    
    NSString *finalResult = [[NSString alloc] initWithBytes:resultUTF8.data()
                                                     length:resultUTF8.size()
                                                   encoding:NSUTF8StringEncoding];
    return finalResult ?: [result copy];
}

- (void)cancelGeneration {
    _isCancelled.store(true);
}

- (NSInteger)memoryUsageMB {
    if (!_model) return 0;
    
    // Get model size estimate
    const size_t size = llama_model_size(_model);
    return (NSInteger)(size / (1024 * 1024));
}

@end
