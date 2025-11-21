#!/bin/bash
cd /root/som/src
make deps
make clean
make deps && make TARGET=server
cd ../..
tar -czvf som-manager-$SOM_VERSION.tar.gz -C som .
cd /root/som/src
make clean
make deps && make TARGET=agent
cd ../..
tar -czvf som-agent-$SOM_VERSION.tar.gz -C som .
mv /root/*.gz /root/packages/