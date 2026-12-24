class_name KvDoor
extends RefCounted
## One leaf of KvDoors.

var house := ""
var to := ""
var frame := Transform3D.IDENTITY    ## at the hinge's foot: x along the shut leaf, y up
var inside := 1.0                    ## the sign of z on the side of the room
var wide := 0.8
var high := 2.0
var angle := 0.0                     ## rad, signed: which way it stands open
var way := 1.0
var open := 0.0                      ## 0 shut … 1
var hold := 0.0
var to_open := 0.0                   ## how far the one who comes has pushed it by now
var fast := false
var gone := false                    ## the storm took it
var leaf: Node3D
var wall: CollisionShape3D


func shut() -> bool:
	return open < 0.15 and not gone
