#!/usr/bin/env bash

IMAGE=quay.io/akshaygupta25/ocpdev-builds-triggers-hello:v1

podman build -t ${IMAGE} -f Containerfile

podman push ${IMAGE}
