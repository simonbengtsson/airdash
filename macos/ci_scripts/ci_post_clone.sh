#!/bin/sh
# Xcode Cloud runs this after cloning the repository
set -e
sh "$CI_PRIMARY_REPOSITORY_PATH/tools/xcode_cloud_setup.sh" macos
