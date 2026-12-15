# Caseflood's Chatwoot: the official image for this Chatwoot version, with our code on top.
# Our changes add no gems, so the stock gems are reused and only the frontend is rebuilt.
# If a change touches Gemfile/Gemfile.lock, build with docker/Dockerfile instead.
ARG CHATWOOT_VERSION=v4.20.3
ARG NODE_VERSION=24.22.1

FROM node:${NODE_VERSION}-alpine AS node

FROM chatwoot/chatwoot:${CHATWOOT_VERSION} AS assets
ARG PNPM_VERSION=10.2.0
ENV NODE_OPTIONS="--max-old-space-size=4096"
COPY --from=node /usr/local/lib/node_modules /usr/local/lib/node_modules
RUN apk add --no-cache build-base \
  && node /usr/local/lib/node_modules/npm/bin/npm-cli.js install -g pnpm@${PNPM_VERSION}
WORKDIR /app
COPY . /app
RUN pnpm i --frozen-lockfile \
  && SECRET_KEY_BASE=precompile_placeholder RAILS_LOG_TO_STDOUT=enabled bundle exec rake assets:precompile \
  && rm -rf spec tests node_modules tmp/cache \
  && mkdir -p log

FROM chatwoot/chatwoot:${CHATWOOT_VERSION}
ARG GIT_SHA=unknown
COPY --from=assets /app /app
RUN echo "${GIT_SHA}" > /app/.git_sha
