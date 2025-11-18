# FastFlowLM auf Linux mit AMD XDNA (Ryzen AI) NPU

Dieses Dokument beschreibt die Einrichtung von AMD XDNA-Treiber/XRT und den Build von FastFlowLM auf Linux.

## Voraussetzungen

- Distribution: Ubuntu 24.04 (oder 24.10/25.04)
- Kernel: 6.10+ (24.10/25.04 erfüllen dies; 24.04 ggf. HWE-Kernel installieren)
- NPU: AMD Ryzen AI (XDNA)

## AMD XDNA-Treiber und XRT installieren

Quelle: https://github.com/amd/xdna-driver

1. System auf Kernel 6.10+ bringen (falls nötig)
   - Ubuntu 24.04 HWE:
     - `sudo apt update`
     - `sudo apt install --install-recommends linux-generic-hwe-24.04`
     - reboot
2. Repository klonen und Submodule holen:
   - `git clone https://github.com/amd/xdna-driver.git`
   - `cd xdna-driver`
   - `git submodule update --init --recursive`
3. Abhängigkeiten installieren und bauen (siehe README im Repo):
   - `sudo ./tools/amdxdna_deps.sh`
   - Anschließend XRT-Basis + XDNA-Plugin gemäß Repo-Anleitung bauen/ installieren.
4. Prüfen:
   - XRT Installationspfad (Standard): `/opt/xilinx/xrt`
   - Gerätedatei vorhanden: `/dev/accel/accel0`
   - Header vorhanden: `/opt/xilinx/xrt/include/xrt/xrt_bo.h`
   - Bibliotheken vorhanden: `/opt/xilinx/xrt/lib/libxrt_coreutil.so`

## Tokenizer/ SentencePiece (optional, empfohlen)

FastFlowLM nutzt Tokenizer (HF tokenizers via tokenizers-cpp) und SentencePiece. Unter Linux:

- Installationsscript für Ubuntu 24.04 liegt bei:
  - `scripts/install_tokenizers_ubuntu_24_04.sh`
- Ausführen:
  - `bash scripts/install_tokenizers_ubuntu_24_04.sh`

Das Script baut und installiert:
- SentencePiece (shared)
- tokenizers-cpp (static)

CMake erkennt die Bibliotheken automatisch (Option `ENABLE_TOKENIZERS=ON`, default ON). Falls nicht, `CMAKE_PREFIX_PATH` setzen oder Libpfade manuell angeben.

## Build von FastFlowLM (Linux)

Systempakete (Beispiel Ubuntu/Debian):

```
sudo apt-get update
sudo apt-get install -y cmake build-essential pkg-config \
  libdrm-dev libavformat-dev libavcodec-dev libavutil-dev libswscale-dev libswresample-dev \
  libcurl4-openssl-dev libboost-program-options-dev
```

Bauen:

```
cd src
mkdir -p build && cd build
cmake .. -DCMAKE_BUILD_TYPE=Release -DXRT_ROOT=/opt/xilinx/xrt
cmake --build . -j
```

Ausführen:

```
cd ../../out
./flm serve llama3.2:1b
```

Hinweise:
- Falls XRT nicht unter `/opt/xilinx/xrt` liegt, `-DXRT_ROOT=/pfad/zu/xrt` setzen.
- Falls Tokenizer/ SentencePiece fehlen, entweder Script ausführen oder `-DENABLE_TOKENIZERS=OFF` setzen (evtl. eingeschränkte Funktionalität).
- Power-Mode-Konfiguration für Linux ist aktuell ein TODO (Windows nutzt `xrt-smi.exe`). Sobald eine Linux-Schnittstelle verfügbar ist, wird diese integriert.
