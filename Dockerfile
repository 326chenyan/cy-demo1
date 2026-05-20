<<<<<<< HEAD
FROM docker.m.daocloud.io/library/ubuntu:22.04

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
    build-essential \
    gcc \
    g++ \
    make \
    python3 \
    python3-pip \
    python3-venv \
    openjdk-17-jdk \
    maven \
    && rm -rf /var/lib/apt/lists/*

# Install Node.js 20 and enable pnpm/yarn via corepack
RUN curl -fsSL https://deb.nodesource.com/setup_20.x | bash - \
    && apt-get update \
    && apt-get install -y --no-install-recommends nodejs \
    && corepack enable \
    && corepack prepare pnpm@9 --activate \
    && npm config set registry https://registry.npmmirror.com \
    && pnpm config set registry https://registry.npmmirror.com \
    && rm -rf /var/lib/apt/lists/*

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
RUN node -v \
    && npm -v \
    && pnpm -v \
    && python3 --version \
    && pip3 --version \
    && java -version \
    && mvn -version \
    && git --version

RUN mkdir -p /installed-agent

EXPOSE 22

ENTRYPOINT ["/opt/ssh_plugin/entrypoint.sh"]

=======
FROM docker.m.daocloud.io/library/ubuntu:22.04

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
    build-essential \
    gcc \
    g++ \
    make \
    python3 \
    python3-pip \
    python3-venv \
    openjdk-17-jdk \
    maven \
    && rm -rf /var/lib/apt/lists/*

# Install Node.js 20 and enable pnpm/yarn via corepack
RUN curl -fsSL https://deb.nodesource.com/setup_20.x | bash - \
    && apt-get update \
    && apt-get install -y --no-install-recommends nodejs \
    && corepack enable \
    && corepack prepare pnpm@9 --activate \
    && npm config set registry https://registry.npmmirror.com \
    && pnpm config set registry https://registry.npmmirror.com \
    && rm -rf /var/lib/apt/lists/*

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
RUN node -v \
    && npm -v \
    && pnpm -v \
    && python3 --version \
    && pip3 --version \
    && java -version \
    && mvn -version \
    && git --version

RUN mkdir -p /installed-agent

EXPOSE 22

ENTRYPOINT ["/opt/ssh_plugin/entrypoint.sh"]

>>>>>>> a50eea3277985e2be9421118defb118b6f32db02
CMD ["bash"]