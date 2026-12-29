# syntax=docker/dockerfile:1
FROM ruby:4.0.10-slim

ENV RAILS_ENV=production \
    BUNDLE_WITHOUT=development:test \
    BUNDLE_PATH=/usr/local/bundle

WORKDIR /redmine

# Build + runtime deps. imagemagick/ghostscript power attachment thumbnails;
# default-mysql-client is used for dump import/console.
RUN apt-get update -qq \
    && apt-get install --no-install-recommends -y \
       build-essential pkg-config git curl \
       default-libmysqlclient-dev default-mysql-client \
       imagemagick ghostscript \
    && rm -rf /var/lib/apt/lists/*

# database.yml is present so the Gemfile picks the mysql2 adapter gem.
COPY Gemfile Gemfile.local ./
COPY config/database.yml config/database.yml
RUN bundle install && rm -rf "${BUNDLE_PATH}"/ruby/*/cache

COPY . .

# Propshaft fingerprinting; dummy key avoids needing the real secret at build.
RUN SECRET_KEY_BASE_DUMMY=1 bundle exec rails assets:precompile

RUN groupadd -r redmine && useradd -r -g redmine redmine \
    && mkdir -p files log tmp/pids public/assets \
    && chown -R redmine:redmine /redmine
USER redmine

EXPOSE 3000
CMD ["bundle", "exec", "puma", "-C", "config/puma.rb"]
