FROM --platform=linux/amd64 ubuntu:22.04
ENV DEBIAN_FRONTEND=noninteractive LANG=C.UTF-8
RUN apt-get update -qq && apt-get install -y -qq \
    curl wget unzip lib32gcc-s1 lib32stdc++6 ca-certificates jq \
    && rm -rf /var/lib/apt/lists/*
RUN useradd -m -s /bin/bash steam
USER steam
WORKDIR /home/steam
RUN mkdir steamcmd && cd steamcmd \
    && curl -sqL "https://steamcdn-a.akamaihd.net/client/installer/steamcmd_linux.tar.gz" | tar zxf - \
    && ./steamcmd.sh +quit > /dev/null 2>&1 || true
COPY --chown=steam:steam entrypoint.sh   /home/steam/entrypoint.sh
COPY --chown=steam:steam install_mods.sh /home/steam/install_mods.sh
RUN chmod +x /home/steam/entrypoint.sh /home/steam/install_mods.sh
VOLUME ["/home/steam/cs2"]
EXPOSE 27015/udp 27015/tcp 27020/udp
ENTRYPOINT ["/home/steam/entrypoint.sh"]
