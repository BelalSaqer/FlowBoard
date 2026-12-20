/// For `ProviderScope.retry`: a provider that fails stays failed, until
/// something asks for it again. Riverpod would otherwise run it up to ten more
/// times. See docs/adr/0006-no-automatic-retry.md.
Duration? neverRetry(int retryCount, Object error) => null;
