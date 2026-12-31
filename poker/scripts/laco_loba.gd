## Nó fixo no peito. A velocidade da gola e a gravidade movem as fitas.
extends Node3D

const COR := Color(0.76, 0.025, 0.055)
var anterior := Vector3.ZERO
var velocidade := Vector3.ZERO
var giro := Vector2.ZERO
var impulso := Vector2.ZERO
var pontas: Array[Node3D] = []
var alcas: Array[Node3D] = []
var primeira := true

func monta(t: Node3D) -> void:
	position = Vector3(0, 0.439, -0.150)
	t._ball(self, 0.011, COR.darkened(0.18), Vector3.ZERO, Vector3(1.0, 1.18, 0.8), false)
	for lado in [-1, 1]:
		var d := float(lado)
		_fita(self, [Vector3(d*0.078,0.023,0.084), Vector3(d*0.06,0.018,0.041), Vector3(d*0.033,0.012,0.013), Vector3.ZERO], t)
		var alca := Node3D.new()
		add_child(alca)
		alcas.append(alca)
		var curva := []
		for i in 21:
			var a := i * TAU / 20.0
			curva.append(Vector3(d*0.022*(1-cos(a)), 0.012*sin(a)+0.006*(1-cos(a)), 0.003*(1-cos(a))))
		_fita(alca, curva, t)
		var ponta := Node3D.new()
		add_child(ponta)
		pontas.append(ponta)
		_fita(ponta, [Vector3.ZERO, Vector3(d*0.009,-0.017,-0.009), Vector3(d*0.017,-0.035,-0.022), Vector3(d*0.025,-0.049,-0.036)], t)

func _fita(p: Node3D, pontos: Array, t: Node3D) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in pontos.size():
		var v: Vector3 = pontos[mini(i+1,pontos.size()-1)] - pontos[maxi(0,i-1)]
		var transversal := v.cross(Vector3.BACK).normalized()
		var altura := v.normalized().cross(transversal)
		for k in 6:
			var normal := transversal*cos(k*TAU/6) + altura*sin(k*TAU/6)
			st.set_normal(normal)
			st.add_vertex(pontos[i]+normal*0.0038)
		if i > 0:
			for k in 6:
				var a := (i-1)*6+k
				var b := (i-1)*6+(k+1)%6
				for j in [a,b,a+6,b,b+6,a+6]:
					st.add_index(j)
	var m := MeshInstance3D.new()
	m.mesh = st.commit()
	var material: StandardMaterial3D = t._mat(COR).duplicate()
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.next_pass = null
	m.material_override = material
	p.add_child(m)

func _process(dt: float) -> void:
	if pontas.size() != 2 or dt <= 0.0:
		return
	var passo := global_position - anterior
	anterior = global_position
	if primeira or dt > 0.12 or passo.length() > 0.4 or not is_visible_in_tree():
		primeira = false
		velocidade = Vector3.ZERO
		giro = Vector2.ZERO
		impulso = Vector2.ZERO
		return
	var v := passo / dt
	var forca := global_basis.orthonormalized().inverse() * (Vector3.DOWN * 9.8 - ((v-velocidade)/dt).limit_length(18.0))
	velocidade = v
	var alvo := Vector2(forca.x*0.036, -forca.z*0.024).limit_length(0.46)
	var n := maxi(1, ceili(dt*120.0))
	var h := dt/n
	for j in n:
		impulso += ((alvo-giro)*145.0-impulso*11.0)*h
		giro = (giro + impulso*h).limit_length(0.52)
	for i in 2:
		pontas[i].rotation = Vector3(clampf(giro.y,-0.045,0.37),0,giro.x*(0.94+i*0.1))
		alcas[i].rotation.z = giro.x*0.19
