FROM rust:1.90-bookworm
RUN test "$(uname -m)" = x86_64 && \
    curl -fsSL https://github.com/bazelbuild/bazelisk/releases/download/v1.31.0/bazelisk-linux-amd64 -o /usr/local/bin/bazel && \
    echo '37c6c243a5a0d2cb6a16a74012c108c47ae9eb5c0455251881e66e7f393a4ce1  /usr/local/bin/bazel' | sha256sum -c - && \
    chmod +x /usr/local/bin/bazel && \
    useradd -m builder && mkdir -p /work/poc && chown -R builder /work
USER builder
WORKDIR /work/poc
COPY --chown=builder:builder . .
ENTRYPOINT ["./scripts/setup-linux-x86_64.sh"]
