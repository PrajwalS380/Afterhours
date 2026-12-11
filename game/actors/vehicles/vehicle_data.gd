class_name VehicleData
extends Resource
## One vehicle model (SYS-W12): how it drives and how it looks. One `.tres` per model in game/data/vehicles/.
## All names are fictional (AC5); shapes are generic, no real car's lines or badges.
## Lengths in metres, speeds in m/s, the side profile with x forward (front = +x) and y up, from the ground (a
## boat: from the bottom of its hull). Boats use `wheelbase` as their turning length and `grip` as how well the hull
## holds a line in the water (low = slides).

@export var id := ""
@export var display_name := ""
@export_enum("car", "bike", "auto", "boat") var kind := "car"
@export var draft := 0.0                  ## boats (SYS-D3): how far the hull sits below the waterline
@export var length := 4.0
@export var width := 1.7
@export var wheelbase := 2.5
@export var wheel_radius := 0.31
@export var track := 1.45                 ## m between left and right wheels
@export var three_wheeler := false        ## one wheel in front (auto-rickshaw)
@export var mass := 1100.0                ## kg (impacts, pushing)
@export var max_speed := 38.0             ## m/s (≈ 137 km/h)
@export var reverse_speed := 7.0
@export var accel := 4.2                  ## m/s² from standstill (falls off toward max_speed)
@export var brake := 9.0                  ## m/s² on dry tarmac
@export var steer_max := 0.6              ## rad at the front wheels, standing still
@export var grip := 0.95                  ## sideways grip in g on dry tarmac (Kalapur's wet roads scale it down)
@export var health := 600.0
@export var seats: Array[Vector3] = []    ## seat positions in the vehicle's space (forward = −z); seat 0 drives
@export var body_profile := PackedVector2Array()   ## the painted lower body, side view
@export var cabin_profile := PackedVector2Array()  ## the glasshouse (a bike's rider area: empty)
@export var cabin_inset := 0.12           ## the cabin is this much narrower on each side
@export var paint := Color("7d1e22")
@export var cabin_material := "glass"     ## "glass" or "canvas" (an auto-rickshaw's hood)
