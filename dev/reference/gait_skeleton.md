# Keypoint skeletons

Landmark names of common pose estimation models, mapped to gaitR's
anatomical names (`<part>_<side>`, side from the participant's view).

## Usage

``` r
gait_skeleton(skeleton = c("mediapipe33", "body25", "coco17", "halpe26"))
```

## Arguments

- skeleton:

  Name of the skeleton.

## Value

A character vector of landmark names in model order (index 1 is the
model's index 0).

## Details

- `mediapipe33`: 'MediaPipe' Pose (BlazePose), 33 landmarks.

- `body25`: 'OpenPose' BODY_25.

- `coco17`: COCO 17 keypoints (used by many models, for example RTMPose,
  YOLO pose, MMPose).

- `halpe26`: Halpe 26 keypoints (COCO plus head, neck, hip centre and
  feet).

## Examples

``` r
gait_skeleton("coco17")
#>  [1] "nose"           "eye_left"       "eye_right"      "ear_left"      
#>  [5] "ear_right"      "shoulder_left"  "shoulder_right" "elbow_left"    
#>  [9] "elbow_right"    "wrist_left"     "wrist_right"    "hip_left"      
#> [13] "hip_right"      "knee_left"      "knee_right"     "ankle_left"    
#> [17] "ankle_right"   
```
