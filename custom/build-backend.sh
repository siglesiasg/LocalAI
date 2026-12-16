#!/bin/bash
# Builds only the grpc-server binary of LocalAI's llama.cpp backend: no GPU kernels,
# which come from the official backend image of the same llama.cpp commit.
# Runs inside quay.io/go-skynet/ci-cache:base-grpc-cuda-13-amd64, with the sources in
# /src, a cache directory in /cache and the result in /out (about 3 minutes, 16 cores).
set -euo pipefail
cp -a /opt/grpc/. /usr/local/
apt-get update -qq && apt-get install -y -qq --no-install-recommends libjpeg-dev zlib1g-dev >/dev/null
export CCACHE_DIR=/cache/ccache RUSTUP_HOME=/cache/rustup CARGO_HOME=/cache/cargo PATH=/cache/cargo/bin:$PATH
command -v cargo >/dev/null || curl --proto '=https' --tlsv1.2 -sSf https://sh.rustup.rs | sh -s -- -y --no-modify-path --profile minimal --default-toolchain 1.100.0
cd /src/backend/cpp/llama-cpp
V=$(sed -n 's/^LLAMA_VERSION?=//p' Makefile)
mkdir -p /tmp/variants && echo "$V" > /tmp/variants/LLAMA_VERSION && touch /tmp/variants/libggml-cpu-none.so
rm -rf ../llama-cpp-cpu-all-build llama-cpp-cpu-all llama-cpp-grpc llama-cpp-rpc-server ggml-shared-libs /out/*
export CMAKE_ARGS="-DCMAKE_C_COMPILER_LAUNCHER=ccache -DCMAKE_CXX_COMPILER_LAUNCHER=ccache"
make llama-cpp-cpu-all BUILD_TYPE= CPU_VARIANTS_DIR=/tmp/variants CPU_ALL_RPC=ON LLGUIDANCE=ON JOBS=16
mkdir -p /out && cp -a llama-cpp-cpu-all ggml-shared-libs /out/ && ls -la /out && echo BUILD-OK
