-- Estado compartilhado entre os controllers do cliente (evita require circular)
return {
	Riding = false,
	Bike = nil, -- Model
	Seat = nil,
	BikeId = nil,
	Config = nil,
	Speed = 0, -- studs/s
	Steer = 0,

	GrauButtonHeld = false, -- botão da tela
	Angle = 0, -- 0..1 equilíbrio do grau
	Zone = 0, -- 0 fora, 1 verde, 2 vermelha
	Locked = false, -- caído / sem controle

	Pending = 0, -- grana acumulada no combo (vinda do servidor)
	Multiplier = 1,
}
