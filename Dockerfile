FROM swift:5.10-jammy

ENV DEBIAN_FRONTEND=noninteractive
ENV TZ=Asia/Shanghai

# Install essential tools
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
    build-essential \
    make \
    python3 \
    python3-pip \
    && rm -rf /var/lib/apt/lists/*

# Install SwiftLint
RUN curl -fsSL https://github.com/realm/SwiftLint/releases/download/0.63.2/swiftlint_linux_amd64.zip -o swiftlint.zip \
    && unzip swiftlint.zip -d swiftlint_tmp \
    && cp swiftlint_tmp/swiftlint /usr/local/bin/ \
    && rm -rf swiftlint.zip swiftlint_tmp \
    && chmod +x /usr/local/bin/swiftlint

# Install SwiftFormat
RUN curl -fsSL https://github.com/nicklockwood/SwiftFormat/releases/download/0.61.1/swiftformat_linux.zip -o swiftformat.zip \
    && unzip swiftformat.zip -d swiftformat_tmp \
    && cp swiftformat_tmp/swiftformat /usr/local/bin/ \
    && rm -rf swiftformat.zip swiftformat_tmp \
    && chmod +x /usr/local/bin/swiftformat

# SSH plugin for Trae/Cursor remote container access
COPY ssh_plugin/ /opt/ssh_plugin/

RUN sed -i 's/\r$//' /opt/ssh_plugin/*.sh \
    && chmod +x /opt/ssh_plugin/*.sh \
    && SSH_PASSWORD=password SSH_PORT=22 /opt/ssh_plugin/install_ssh.sh

WORKDIR /app

COPY repo/ /app/

# Create a clean initial git state for rollout diff collection
RUN rm -rf .git \
    && git config --global user.email "annotator@example.com" \
    && git config --global user.name "annotator" \
    && git init \
    && git add . \
    && git commit -m "initial commit"

# Lightweight environment checks only.
# Do not run project-specific tests here, because different repos use different commands.
RUN swift --version \
    && swiftlint --version \
    && swiftformat --version \
    && git --version

RUN mkdir -p /installed-agent

EXPOSE 22

ENTRYPOINT ["/opt/ssh_plugin/entrypoint.sh"]

CMD ["bash"]
