FROM docker.m.daocloud.io/library/ubuntu:22.04

ENV DEBIAN_FRONTEND=noninteractive
ENV TZ=Asia/Shanghai
ENV SWIFT_VERSION=5.10

RUN apt-get update && apt-get install -y --no-install-recommends \
    git \
    curl \
    wget \
    ca-certificates \
    bash \
    zsh \
    vim \
    nano \
    tmux \
    procps \
    patch \
    unzip \
    zip \
    xz-utils \
    build-essential \
    gcc \
    g++ \
    make \
    libicu-dev \
    libatomic1 \
    libxml2 \
    libsqlite3-dev \
    && rm -rf /var/lib/apt/lists/*

RUN wget -q https://download.swift.org/swift-${SWIFT_VERSION}-release/ubuntu2204/swift-${SWIFT_VERSION}-RELEASE/swift-${SWIFT_VERSION}-RELEASE-ubuntu22.04.tar.gz && \
    tar -xzf swift-${SWIFT_VERSION}-RELEASE-ubuntu22.04.tar.gz -C /usr/share && \
    rm swift-${SWIFT_VERSION}-RELEASE-ubuntu22.04.tar.gz && \
    ln -sf /usr/share/swift/usr/bin/swift /usr/bin/swift && \
    ln -sf /usr/share/swift/usr/bin/swiftc /usr/bin/swiftc && \
    ln -sf /usr/share/swift/usr/bin/swift-format /usr/bin/swift-format

RUN swift package tool --toolchain /usr/share/swift swiftlint --version 2>/dev/null || \
    (git clone https://github.com/realm/SwiftLint.git /tmp/swiftlint && \
     cd /tmp/swiftlint && \
     git checkout 0.55.1 && \
     swift build --configuration release --toolchain /usr/share/swift -Xswiftc -target -- -Xswiftc x86_64-unknown-linux-gnu && \
     cp .build/release/swiftlint /usr/bin/swiftlint && \
     rm -rf /tmp/swiftlint)

RUN git clone --depth 1 https://github.com/nicklockwood/SwiftFormat.git /tmp/swiftformat && \
    cd /tmp/swiftformat && \
    git checkout 0.54.0 && \
    swift build --configuration release --toolchain /usr/share/swift -Xswiftc -target -- -Xswiftc x86_64-unknown-linux-gnu && \
    cp .build/release/swiftformat /usr/bin/swiftformat && \
    rm -rf /tmp/swiftformat

COPY ssh_plugin/ /opt/ssh_plugin/

RUN sed -i 's/\r$//' /opt/ssh_plugin/*.sh \
    && chmod +x /opt/ssh_plugin/*.sh \
    && SSH_PASSWORD=password SSH_PORT=22 /opt/ssh_plugin/install_ssh.sh || true

WORKDIR /app

COPY repo/ /app/

RUN rm -rf .git \
    && git config --global user.email "annotator@example.com" \
    && git config --global user.name "annotator" \
    && git init \
    && git add . \
    && git commit -m "initial commit"

RUN swift --version \
    && swiftlint --version \
    && swiftformat --version \
    && git --version

RUN mkdir -p /installed-agent

EXPOSE 22

ENTRYPOINT ["/opt/ssh_plugin/entrypoint.sh"]

CMD ["bash"]
