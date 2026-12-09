#!/bin/bash
# e2e_test_docker.sh - test de containers van buitenaf (router-1 poorten 8081 en 8444)
SERVER="${SERVER:-10.10.20.1}"
DIR="$(cd "$(dirname "$0")/.." && pwd)"
URL1="http://$SERVER:8081" URL2="https://$SERVER:8444" bash "$DIR/e2e_test.sh"
