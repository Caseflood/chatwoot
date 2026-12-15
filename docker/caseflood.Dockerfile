# Caseflood's Chatwoot: the official image for this Chatwoot version, with our code on top.
# Our changes add no gems, so the stock gems are reused and only the frontend is rebuilt.
# If a change touches Gemfile/Gemfile.lock, build with docker/Dockerfile instead.
ARG CHATWOOT_VERSION=v4.20.3
FROM chatwoot/chatwoot:${CHATWOOT_VERSION}

ARG PNPM_VERSION=10.2.0
ARG GIT_SHA=unknown
WORKDIR /app

RUN apk add --no-cache build-base \
  && node /usr/local/lib/node_modules/npm/bin/npm-cli.js install -g pnpm@${PNPM_VERSION}

COPY . /app

RUN pnpm i --frozen-lockfile \
  && SECRET_KEY_BASE=precompile_placeholder RAILS_LOG_TO_STDOUT=enabled bundle exec rake assets:precompile \
  && rm -rf spec tests node_modules tmp/cache /root/.local/share/pnpm /root/.cache \
  && mkdir -p /app/log \
  && echo "${GIT_SHA}" > /app/.git_sha \
  && apk del build-base
