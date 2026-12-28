#!/bin/bash 

export WORKSPACE=${WORKSPACE:-${BASH_SOURCE%/*}}
export APP_NAME=${APP_NAME:-minecraft}
export STACK_NAME=${STACK_NAME:-minecraft}
export DOCKER_IMAGE=${DOCKER_IMAGE:-local/minecraft/bedrock:latest}
export IPV6_SUBNET=${IPV6_SUBNET?Need IPV6_SUBNET (e.g. 2001:db8:c::1:0/120)}
export IPV6_GATEWAY=${IPV6_GATEWAY?Need IPV6_GATEWAY (e.g. 2001:db8:c::1:1)}
export IPV6_ADDRESS=${IPV6_ADDRESS?Need IPV6_ADDRESS (e.g. 2001:db8:c::1:2)}
export BEDROCK_VERSION=${BEDROCK_VERSION:-1.26.71.1}

cd $WORKSPACE || exit $?

echo "using: $APP_NAME, bedrock_version=${BEDROCK_VERSION}"

echo "building images with buildx bake"
docker buildx bake -f docker-bake.hcl local-bedrock || exit $?

echo "starting with docker compose"
APP_NAME=$APP_NAME DOCKER_IMAGE=$DOCKER_IMAGE IPV6_SUBNET=$IPV6_SUBNET IPV6_GATEWAY=$IPV6_GATEWAY IPV6_ADDRESS=$IPV6_ADDRESS BEDROCK_VERSION=$BEDROCK_VERSION docker compose up -d --build --force-recreate

