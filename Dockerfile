FROM swift:5.10-jammy

ENV DEBIAN_FRONTEND=noninteractive
ENV TZ=Asia/Shanghai

RUN apt-get update && apt-get install -y --no-install-recommends \
    git \
    openssh-server \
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
    make \
    && rm -rf /var/lib/apt/lists/*

ARG SWIFTLINT_VERSION=0.57.1
RUN curl -fsSL "https://github.com/realm/SwiftLint/releases/download/${SWIFTLINT_VERSION}/swiftlint_linux" \
    -o /usr/local/bin/swiftlint \
    && chmod +x /usr/local/bin/swiftlint

ARG SWIFTFORMAT_VERSION=0.54.6
RUN curl -fsSL "https://github.com/nicklockwood/SwiftFormat/releases/download/${SWIFTFORMAT_VERSION}/swiftformat_linux" \
    -o /usr/local/bin/swiftformat \
    && chmod +x /usr/local/bin/swiftformat

COPY ssh_plugin/ /opt/ssh_plugin/

RUN sed -i 's/\r$//' /opt/ssh_plugin/*.sh \
    && chmod +x /opt/ssh_plugin/*.sh \
    && SSH_PASSWORD=password SSH_PORT=22 /opt/ssh_plugin/install_ssh.sh

WORKDIR /app

COPY repo/ /app/

RUN rm -rf .git \
    && git config --global user.email "annotator@example.com" \
    && git config --global user.name "annotator" \
    && git init \
    && git add . \
    && git commit -m "initial commit"

RUN swift --version \
    && swiftlint version \
    && swiftformat --version \
    && git --version

RUN mkdir -p /installed-agent

EXPOSE 22

ENTRYPOINT ["/opt/ssh_plugin/entrypoint.sh"]

CMD ["bash"]
