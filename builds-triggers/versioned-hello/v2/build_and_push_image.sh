#!/usr/bin/env bash

IMAGE=quay.io/akshaygupta25/ocpdev-builds-triggers-hello:v2

podman build -t ${IMAGE} -f Containerfile

podman push ${IMAGE}
