.PHONY: test dist image
GO ?= go
LDFLAGS := -s -w -buildid=

test:
	$(GO) test ./...

dist:
	mkdir -p dist
	CGO_ENABLED=0 GOOS=linux GOARCH=amd64 $(GO) build -trimpath -ldflags="$(LDFLAGS)" -o dist/server-linux-amd64 ./cmd/server
	CGO_ENABLED=0 GOOS=linux GOARCH=arm64 $(GO) build -trimpath -ldflags="$(LDFLAGS)" -o dist/server-linux-arm64 ./cmd/server

image:
	docker build -t go-ship:local .
