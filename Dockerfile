FROM golang:1.24-alpine
WORKDIR /src
COPY . .
RUN go build -o /usr/local/bin/server ./cmd/server
EXPOSE 8080
ENTRYPOINT ["/usr/local/bin/server", "0.0.0.0:8080"]
