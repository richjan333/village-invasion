extends SceneTree
func _initialize():
 var m=load("res://assets/tripo/kaja_rig.glb").instantiate()
 root.add_child(m)
 for s in m.find_children("*", "Skeleton3D",true,false):
  for i in s.get_bone_count():
   if i<9 or i in [13,14,15,26,27,28]: print("BONE ",i," ",s.get_bone_name(i)," pose ",s.get_bone_pose_rotation(i)," pos ",s.get_bone_pose_position(i)," rest ",s.get_bone_global_rest(i).origin, " scale ",s.get_bone_pose_scale(i))
 m.free()
 quit()
