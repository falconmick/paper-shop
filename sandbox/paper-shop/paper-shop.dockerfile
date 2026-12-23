FROM debian:trixie-slim AS tools
ARG TARGETARCH
RUN test "$TARGETARCH" = amd64 && apt-get update && apt-get install -y --no-install-recommends \
    ca-certificates curl libatomic1 libicu76 libssl3t64 zlib1g libgssapi-krb5-2

WORKDIR /tmp
RUN curl -fsSL --retry 3 https://nodejs.org/dist/v26.15.1/node-v26.15.1-linux-x64.tar.gz -o node.tgz && \
    echo '1866b4e5a0116e006cdffd40c32980429760613406df18fa5e8900efd0a662cd  node.tgz' | sha256sum -c - && \
    tar -xzf node.tgz -C /usr/local --strip-components=1 && node -p 'process.release.lts'

# The npm package downloads the native runtime on first launch. Include it in the image.
RUN npm install -g --no-audit --no-fund t3@0.1.17 && t3 --version && \
    mkdir -p /opt && mv /root/.t3/runtime/versions/0.1.17 /opt/paper-shop-t3 && \
    chmod -R a+rX /opt/paper-shop-t3 && ln -sfn /opt/paper-shop-t3/t3 /usr/local/bin/t3

RUN curl -fsSL --retry 3 https://builds.dotnet.microsoft.com/dotnet/Sdk/11.0.101/dotnet-sdk-11.0.101-linux-x64.tar.gz -o sdk.tgz && \
    echo '295c0ef8402bc44557afca3ec502aae5cff0fd3b0311e3aa617b15b04d5346bec039012c109fc27f116ab4db2b96f3af0846d72b38dfc5fd7d1aa2c0fc2d6c06  sdk.tgz' | sha512sum -c - && \
    mkdir -p /usr/local/share/dotnet && tar -xzf sdk.tgz -C /usr/local/share/dotnet && \
    ln -s /usr/local/share/dotnet/dotnet /usr/local/bin/dotnet && dotnet --version

FROM scratch
COPY --from=tools /usr/local/ /usr/local/
COPY --from=tools /opt/paper-shop-t3/ /opt/paper-shop-t3/
COPY --from=tools /usr/lib/x86_64-linux-gnu/libatomic.so.1* /usr/lib/x86_64-linux-gnu/
COPY --from=tools /usr/lib/x86_64-linux-gnu/libicu*.so.76* /usr/lib/x86_64-linux-gnu/
COPY --chmod=0755 paper-shop-key.sh /usr/local/bin/paper-shop-key
COPY --chmod=0644 github_known_hosts /usr/local/etc/paper-shop-github-hosts
