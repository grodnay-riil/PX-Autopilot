#!/bin/bash
# Run the XRCE-DDS Agent in a Docker container for PX4 communication with ros2
docker run --network host --rm -it ubuntu-xrcedds-suite:v3.0.1 xrce_agent udp4 -p 8888  --bind 127.0.0.1
