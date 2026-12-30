extends SceneTree
## Saca del soldado detallado solo los brazos, para la primera persona: godot --headless --path . -s herramientas/cortar_brazos.gd
## Quedan en modelos/brazos_*.res con sus pesos, así que los mueve el mismo esqueleto.

func _init() -> void:
	var todo := (load("res://modelos/soldado.glb") as PackedScene).instantiate()
	for cual: String in ["camisa", "guantes", "manos", "reloj"]:
		var de := todo.find_child(cual, true, false) as MeshInstance3D
		var sale := ArrayMesh.new()
		var n := 0
		for k in de.mesh.get_surface_count():
			var a: Array = de.mesh.surface_get_arrays(k)
			var huesos: PackedInt32Array = a[Mesh.ARRAY_BONES]
			var pesos: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
			var por := huesos.size() / (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
			# Un bind de la piel no es el hueso: se traduce
			var suyo := func(v: int) -> float:
				var s := 0.0
				for j in por:
					var nombre := String(de.skin.get_bind_name(huesos[v * por + j]))
					if nombre == "":
						nombre = String((de.get_parent() as Skeleton3D).get_bone_name(de.skin.get_bind_bone(huesos[v * por + j])))
					if nombre.contains("brazo") or nombre.contains("mano"):
						s += pesos[v * por + j]
				return s
			var indices: PackedInt32Array = a[Mesh.ARRAY_INDEX]
			var es := {}
			var orden: PackedInt32Array = []
			var nuevos: PackedInt32Array = []
			for t in range(0, indices.size(), 3):
				if (0.0 + suyo.call(indices[t]) + suyo.call(indices[t + 1]) + suyo.call(indices[t + 2])) / 3.0 < 0.62:
					continue
				for q in 3:
					var v := indices[t + q]
					if not es.has(v):
						es[v] = orden.size()
						orden.append(v)
					nuevos.append(es[v])
			if nuevos.is_empty():
				continue
			var b := []
			b.resize(Mesh.ARRAY_MAX)
			for tipo in Mesh.ARRAY_MAX:
				if a[tipo] == null or tipo == Mesh.ARRAY_INDEX:
					continue
				var cada: int = a[tipo].size() / (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
				var lista: Variant = a[tipo].duplicate()
				lista.resize(orden.size() * cada)
				for i in orden.size():
					for j in cada:
						lista[i * cada + j] = a[tipo][orden[i] * cada + j]
				b[tipo] = lista
			b[Mesh.ARRAY_INDEX] = nuevos
			sale.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, b, [], {}, Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS if por == 8 else 0)
			var m := StandardMaterial3D.new()
			m.resource_name = de.mesh.surface_get_material(k).resource_name
			sale.surface_set_material(sale.get_surface_count() - 1, m)
			n += nuevos.size() / 3
		print(cual, " ", n)
		ResourceSaver.save(sale, "res://modelos/brazos_%s.res" % cual, ResourceSaver.FLAG_COMPRESS)
	var r := []
	var e := todo.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var inv: Transform3D = Soldado.RIFLE.affine_inverse()
	for i in 14: r.append(e.get_bone_global_rest(i).origin)
	print("hombros ", r[1], r[4], " codo ", r[2], r[5], " mano ", r[3], r[6], "\n en el rifle ", inv * r[3], inv * r[6])
	quit()
