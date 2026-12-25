#!/bin/bash
# lib2.sh NAME : package of mix with the library $R/so/NAME
R=$HOME/r; rm -rf $R/pkg/$1; cp -a $R/pkg/mix $R/pkg/$1; cp $R/so/$1/* $R/pkg/$1/
