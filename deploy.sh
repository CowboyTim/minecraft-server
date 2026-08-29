#!/bin/bash 

export WORKSPACE=${WORKSPACE:-${BASH_SOURCE%/*}}
export APP_NAME=${APP_NAME:-minecraft}
export STACK_NAME=${STACK_NAME:-minecraft}
export DOCKER_IMAGE=${DOCKER_IMAGE:-local/minecraft/server:latest}
export IPV6_SUBNET=${IPV6_SUBNET?Need IPV6_SUBNET (e.g. 2001:db8:c::1:0/120)}
export IPV6_GATEWAY=${IPV6_GATEWAY?Need IPV6_GATEWAY (e.g. 2001:db8:c::1:1)}
export IPV6_ADDRESS=${IPV6_ADDRESS?Need IPV6_ADDRESS (e.g. 2001:db8:c::1:2)}
export MAX_MEMORY=${MAX_MEMORY:-1G}

cd $WORKSPACE || exit $?

echo "using: $APP_NAME, memory=${MAX_MEMORY}"

echo "building images with buildx bake"
docker buildx bake -f docker-bake.hcl local || exit $?

echo "starting with docker compose"
APP_NAME=$APP_NAME DOCKER_IMAGE=$DOCKER_IMAGE IPV6_SUBNET=$IPV6_SUBNET IPV6_GATEWAY=$IPV6_GATEWAY IPV6_ADDRESS=$IPV6_ADDRESS MAX_MEMORY=$MAX_MEMORY docker compose up -d
