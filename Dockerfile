FROM ubuntu:latest

ENV DEBIAN_FRONTEND=noninteractive

RUN apt update && apt upgrade -y && apt install -y git && \
  git clone https://github.com/asterisk/asterisk.git && \
  cd /asterisk && ./contrib/scripts/install_prereq install && \
  ./configure && make && make install && cd / && \
  rm -rf /asterisk

RUN apt install -y python3 python3-venv pip curl jq xq && \
    python3 -m venv asterisk-scripts-venv && \
    /asterisk-scripts-venv/bin/pip install paho-mqtt

