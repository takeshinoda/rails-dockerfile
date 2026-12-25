FROM ubuntu:26.04

MAINTAINER takeshinoda<takeshinoda@gmail.com>

# timezone
RUN ln -sf /usr/share/zoneinfo/Japan /etc/localtime

ENV DEBIAN_FRONTEND noninteractive

RUN apt-get update
RUN apt-get -y upgrade

# locale
RUN apt-get install -y locales tzdata

ENV LANGUAGE C
ENV LC_ALL C
ENV LANG C

# ruby build
RUN apt-get install -y autoconf bison build-essential libssl-dev libyaml-dev libreadline-dev zlib1g-dev libncurses-dev libffi-dev libgdbm6t64 libgdbm-dev

# rbenv-build
RUN apt-get install -y curl git ca-certificates

# pg
RUN apt-get install -y libpq-dev

RUN apt-get clean

# install rbenv
RUN git clone https://github.com/rbenv/rbenv.git /usr/share/rbenv
RUN git clone https://github.com/rbenv/ruby-build.git /usr/share/rbenv/plugins/ruby-build

ENV PATH /usr/share/rbenv/bin:$PATH
ENV RBENV_ROOT /usr/share/rbenv

WORKDIR /usr/share/rbenv/plugins/ruby-build
RUN ./install.sh
WORKDIR /root

RUN echo 'export RBENV_ROOT=/usr/share/rbenv' > /etc/profile.d/rbenv.sh
RUN echo 'export PATH=$RBENV_ROOT/bin:$PATH' >> /etc/profile.d/rbenv.sh
RUN echo 'eval "$(rbenv init -)"' >> /etc/profile.d/rbenv.sh
RUN echo 'eval "$(rbenv init -)"' >> /etc/bash.bashrc

# install ruby
# Ruby 2.2.0 is older than C23 and the checks that the compiler of Ubuntu 26.04 has by default.
RUN CC="gcc -std=gnu99 -fpermissive" RUBY_CONFIGURE_OPTS=--disable-install-doc rbenv install 2.2.0
# The OpenSSL that rbenv builds for it has no certificates of its own.
ENV SSL_CERT_FILE /etc/ssl/certs/ca-certificates.crt
RUN rbenv global 2.2.0
RUN rbenv rehash

RUN echo 'install: --no-document' > ~/.gemrc
RUN echo 'update: --no-document' >> ~/.gemrc
# Bundler picks the versions that still run on Ruby 2.2; gem install takes the newest and fails.
# loofah 2.21 does not work with the nokogiri for Ruby 2.2.
RUN bash -l -c 'gem install bundler -v 1.17.3'
RUN mkdir /tmp/gems && cd /tmp/gems && \
    printf 'source "https://rubygems.org"\ngem "rails", "4.2.0"\ngem "pg", "~> 0.15"\ngem "loofah", "< 2.21"\n' > Gemfile && \
    bash -l -c 'CC="gcc -std=gnu99 -fpermissive" bundle install --system' && rm -r /tmp/gems

