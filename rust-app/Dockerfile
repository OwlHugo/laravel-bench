FROM rust:1.100 AS build
WORKDIR /app
COPY . /app
RUN cargo build --release && cp target/release/rust-app /rust-app

FROM debian:trixie-slim
WORKDIR /app
COPY --from=build /app/public /app/public
COPY --from=build /app/resources /app/resources
COPY --from=build /app/storage /app/storage
COPY --from=build /rust-app /app/rust-app
CMD export APP_KEY=$(./rust-app key:generate --show) && ./rust-app migrate --force && exec ./rust-app
