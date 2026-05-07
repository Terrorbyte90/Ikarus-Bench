#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

/// Objective-C wrapper for llama.cpp C API
/// This bridges the C++ llama.cpp library to Swift
@interface LlamaCppBridge : NSObject

/// Initialize with model file path (convenience; uses default tuning).
- (nullable instancetype)initWithModelPath:(NSString *)modelPath
                             contextSize:(uint32_t)contextSize
                                   error:(NSError **)error;

/// Initialize with explicit iPhone-optimized tuning params.
/// - threads: 1..8 (iPhone 17 has 6 perf cores; default 6)
/// - batch:   128..2048 (default 512; bridge may clamp to n_ctx/2 if smaller)
/// - flashAttention: enable llama.cpp flash-attn kernel
/// - useMetal: true = offload all layers to GPU; false = CPU only
- (nullable instancetype)initWithModelPath:(NSString *)modelPath
                             contextSize:(uint32_t)contextSize
                                 threads:(int32_t)threads
                                   batch:(uint32_t)batch
                          flashAttention:(BOOL)flashAttention
                                useMetal:(BOOL)useMetal
                                   error:(NSError **)error;

/// Run text generation with streaming
- (NSString *)generateWithPrompt:(NSString *)prompt
                       maxTokens:(int)maxTokens
                    temperature:(float)temperature
                          topP:(float)topP
                     onToken:(nullable void (^)(NSString * _Nullable))onToken
                       error:(NSError **)error;

/// Cancel ongoing generation
- (void)cancelGeneration;

/// Get current memory usage in MB
- (NSInteger)memoryUsageMB;

@end

NS_ASSUME_NONNULL_END
