#!/usr/bin/env bash
set -euo pipefail

# Installs SentencePiece and tokenizers-cpp from source on Ubuntu 24.04.
# - SentencePiece builds shared libs (libsentencepiece.so)
# - tokenizers-cpp builds static libs (libtokenizers_cpp.a, libtokenizers_c.a)
# - Also installs Rust toolchain as required by tokenizers-cpp
#
# After running, reconfigure CMake. It should detect libraries automatically
# (or set -DENABLE_TOKENIZERS=ON explicitly).

if ! command -v apt-get >/dev/null 2>&1; then
  echo "This installer expects apt-get (Ubuntu/Debian)." >&2
  exit 1
fi

sudo apt-get update
sudo apt-get install -y git cmake build-essential pkg-config \
  libprotobuf-dev protobuf-compiler libgflags-dev libgoogle-glog-dev libcurl4-openssl-dev \
  libabsl-dev curl libavformat-dev libavcodec-dev libavutil-dev libswscale-dev libswresample-dev

# Install rustup if not present
if ! command -v rustup >/dev/null 2>&1; then
  curl --proto '=https' --tlsv1.2 -sSf https://sh.rustup.rs | sh -s -- -y
  export PATH="$HOME/.cargo/bin:$PATH"
fi

if ! command -v cargo >/dev/null 2>&1; then
  export PATH="$HOME/.cargo/bin:$PATH"
fi

mkdir -p "$HOME/.local/src"
cd "$HOME/.local/src"

# Build and install SentencePiece
if [ ! -d sentencepiece ]; then
  git clone --depth=1 https://github.com/google/sentencepiece.git
fi
cd sentencepiece
mkdir -p build && cd build
cmake -DCMAKE_BUILD_TYPE=Release -DSPM_ENABLE_TCMALLOC=OFF -DSPM_ENABLE_SHARED=ON ..
make -j"$(nproc)"
sudo make install
sudo ldconfig
cd ../..

# Build tokenizers-cpp
if [ ! -d tokenizers-cpp ]; then
  git clone --depth=1 https://github.com/mlc-ai/tokenizers-cpp.git
fi
cd tokenizers-cpp
mkdir -p build && cd build
cmake -DCMAKE_BUILD_TYPE=Release ..
make -j"$(nproc)"

# Optionally install to /usr/local
sudo make install || true
sudo ldconfig || true

echo
echo "Done. If CMake still cannot find tokenizers_cpp, set CMAKE_PREFIX_PATH to where it was installed,"
echo "or set TOKENIZERS_CPP_LIB/TOKENIZERS_C_LIB/SENTENCEPIECE_LIB manually."
