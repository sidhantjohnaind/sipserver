#!/bin/bash
# =====================================================================
# build_wsl_linux.sh - Build Linux B2BUA Binary in WSL
# =====================================================================

SCRIPT_DIR="$( cd "$( dirname "${BASH_SOURCE[0]}" )/.." &> /dev/null && pwd )"
cd "$SCRIPT_DIR"

echo "====================================================================="
echo "    Building JioFiber SIP B2BUA for Linux (x86_64)"
echo "====================================================================="

# Ensure build tools are installed
if ! command -v g++ &> /dev/null; then
    echo "[*] Installing GCC and build dependencies..."
    sudo apt-get update && sudo apt-get install -y build-essential libssl-dev libopencore-amrnb-dev
fi

PJ_DIR="$SCRIPT_DIR/third_party/pjproject-2.15.1"

if [ ! -d "$SCRIPT_DIR/wsl_objs" ] || [ -z "$(ls -A "$SCRIPT_DIR/wsl_objs" 2>/dev/null)" ]; then
    echo "[*] Pre-built wsl_objs not found; running full build via src/build_wsl.py..."
    python3 "$SCRIPT_DIR/src/build_wsl.py"
    exit $?
fi

echo "[*] Compiling src/b2bua.cpp and linking with pre-built objects..."

g++ -O2 -std=c++17 \
    -DPJ_LINUX=1 -DPJ_HAS_IPV6=1 -D_GNU_SOURCE \
    -DPJ_HAS_NETINET_TCP_H=1 -DPJ_HAS_LIMITS_H=1 \
    -DPJ_SOCK_HAS_INET_PTON=1 -DPJ_SOCK_HAS_INET_NTOP=1 -DPJ_SOCK_HAS_INET_ATON=1 \
    -DPJMEDIA_AUDIO_DEV_HAS_NULL_AUDIO=1 -DPJMEDIA_AUDIO_DEV_HAS_WMME=0 \
    -DPJMEDIA_AUDIO_DEV_HAS_ALSA=0 -DPJMEDIA_AUDIO_DEV_HAS_PORTAUDIO=0 \
    -DPJMEDIA_HAS_G711_CODEC=1 -DPJMEDIA_HAS_G722_CODEC=0 \
    -DPJMEDIA_HAS_GSM_CODEC=0 -DPJMEDIA_HAS_SPEEX_CODEC=0 \
    -DPJMEDIA_HAS_SPEEX_AEC=0 -DPJMEDIA_HAS_WEBRTC_AEC=0 \
    -DPJMEDIA_HAS_WEBRTC_AEC3=0 -DPJMEDIA_HAS_ILBC_CODEC=0 -DPJMEDIA_HAS_SRTP=0 \
    -I"$PJ_DIR" \
    -I"$PJ_DIR/pjlib/include" \
    -I"$PJ_DIR/pjlib-util/include" \
    -I"$PJ_DIR/pjnath/include" \
    -I"$PJ_DIR/pjmedia/include" \
    -I"$PJ_DIR/pjsip/include" \
    -I"$PJ_DIR/third_party/resample/include" \
    -I"$SCRIPT_DIR/third_party/opencore-amr/include" \
    -c src/b2bua.cpp -o wsl_objs/0_b2bua.o

if [ $? -eq 0 ]; then
    g++ wsl_objs/*.o -o bin/linux-amd64/b2bua -lopencore-amrnb -lssl -lcrypto -lpthread -lm
    cp bin/linux-amd64/b2bua b2bua
    echo ""
    echo "====================================================================="
    echo " [SUCCESS] Compiled bin/linux-amd64/b2bua successfully!"
    echo "====================================================================="
else
    echo "[!] Build failed."
    exit 1
fi
