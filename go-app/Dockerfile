FROM golang:1.27 AS build
WORKDIR /src
COPY go.mod go.sum ./
RUN go mod download
COPY . .
RUN CGO_ENABLED=0 go build -o /app-bin .

FROM debian:trixie-slim
RUN apt-get update && apt-get install -y --no-install-recommends curl ca-certificates && rm -rf /var/lib/apt/lists/*
WORKDIR /app
COPY --from=build /src/public /app/public
COPY --from=build /src/storage /app/storage
COPY --from=build /app-bin /app/app
CMD export APP_KEY=$(./app key:generate --show) && ./app migrate --force && exec ./app
