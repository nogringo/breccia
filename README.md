# Breccia

A Dart script that discovers Nostr relays, checks their online status, and publishes the list as a DVM result event (NIP-90).

## What it does

1. Fetches kind 10002 events (relay lists) from NIP-77 compatible relays
2. Extracts and normalizes relay URLs (RFC 3986)
3. Checks which relays are online
4. Publishes the online relay list sorted by popularity as a DVM result event (kind 6301)

## Configuration

Copy `.env.example` to `.env` and configure:

```bash
cp .env.example .env
```

| Variable | Description | Default |
|----------|-------------|---------|
| `NSEC` | Your Nostr private key (nsec format) | - |
| `SOURCE_RELAYS` | NIP-77 compatible relays to sync from | `wss://nostr-01.uid.ovh,wss://nostr-02.uid.ovh` |
| `FETCH_BATCH_SIZE` | Number of events to fetch per batch | `500` |
| `VERIFY_EVENTS` | Verify event signatures | `false` |
| `CHECK_BATCH_SIZE` | Number of relays to check concurrently | `100` |
| `CHECK_TIMEOUT_SECONDS` | Timeout for relay connection check | `5` |

## Usage

### Local

```bash
# Install dependencies
dart pub get

# Run the script
dart run bin/breccia.dart
```

### Docker

```bash
# Build and run
docker compose up -d --build

# View logs
docker compose logs -f
```

The Docker container runs the script every hour via cron.

### Docker (from GitHub Container Registry)

```bash
docker pull ghcr.io/nogringo/breccia:main

docker run -v ./data.db:/app/data.db -v ./.env:/app/.env:ro ghcr.io/nogringo/breccia:main
```

## Output

The script publishes a DVM result event (kind 6301) with:

- `content`: JSON array of online relay URLs, sorted by most used first
- `tags`: `[["i", "online-relays", "text"], ["p", "<pubkey>"]]`
