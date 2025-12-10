FROM dart:stable AS build

WORKDIR /app

COPY . .
RUN dart pub get
RUN dart compile exe bin/publish_online_relays.dart -o bin/publish_online_relays

FROM debian:bookworm-slim

RUN apt-get update && apt-get install -y \
    ca-certificates \
    cron \
    && rm -rf /var/lib/apt/lists/*

WORKDIR /app

COPY --from=build /app/bin/publish_online_relays /app/bin/publish_online_relays
COPY .env.example /app/.env.example

# Create cron job to run every hour
RUN echo "0 * * * * cd /app && /app/bin/publish_online_relays >> /var/log/nostr_publish.log 2>&1" > /etc/cron.d/nostr-publish \
    && chmod 0644 /etc/cron.d/nostr-publish \
    && crontab /etc/cron.d/nostr-publish \
    && touch /var/log/nostr_publish.log

CMD cron && tail -f /var/log/nostr_publish.log
