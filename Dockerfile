FROM docker.m.daocloud.io/library/swift:5.10-jammy AS tools-builder

ENV DEBIAN_FRONTEND=noninteractive

RUN apt-get update && apt-get install -y --no-install-recommends \
    git \
    ca-certificates \
    && rm -rf /var/lib/apt/lists/*

RUN git clone --depth 1 https://github.com/realm/SwiftLint.git /tmp/SwiftLint \
    && cd /tmp/SwiftLint \
    && swift build -c release --product swiftlint \
    && install -m 0755 .build/release/swiftlint /usr/local/bin/swiftlint \
    && rm -rf /tmp/SwiftLint

RUN git clone --depth 1 https://github.com/nicklockwood/SwiftFormat.git /tmp/SwiftFormat \
    && cd /tmp/SwiftFormat \
    && swift build -c release --product swiftformat \
    && install -m 0755 .build/release/swiftformat /usr/local/bin/swiftformat \
    && rm -rf /tmp/SwiftFormat

FROM docker.m.daocloud.io/library/swift:5.10-jammy

ENV DEBIAN_FRONTEND=noninteractive
ENV TZ=Asia/Shanghai

RUN apt-get update && apt-get install -y --no-install-recommends \
    git \
    openssh-server \
    ca-certificates \
    bash \
    zsh \
    procps \
    patch \
    make \
    && rm -rf /var/lib/apt/lists/*

COPY --from=tools-builder /usr/local/bin/swiftlint /usr/local/bin/swiftlint
COPY --from=tools-builder /usr/local/bin/swiftformat /usr/local/bin/swiftformat

COPY ssh_plugin/ /opt/ssh_plugin/

RUN sed -i 's/\r$//' /opt/ssh_plugin/*.sh \
    && chmod +x /opt/ssh_plugin/*.sh \
    && SSH_PASSWORD=password SSH_PORT=22 /opt/ssh_plugin/install_ssh.sh

WORKDIR /app

COPY . /app/

RUN rm -rf .git \
    && git config --global user.email "annotator@example.com" \
    && git config --global user.name "annotator" \
    && git init \
    && git add . \
    && git commit -m "initial commit"

RUN swift --version \
    && swiftlint version \
    && swiftformat --version \
    && git --version \
    && make --version | head -n 1

RUN mkdir -p /installed-agent

EXPOSE 22

ENTRYPOINT ["/opt/ssh_plugin/entrypoint.sh"]

CMD ["bash"]
