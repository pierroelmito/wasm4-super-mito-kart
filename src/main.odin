package main

import "w4"

//import "base:runtime"
import "core:math"
//import "core:math/rand"

State :: enum {
	Main,
}

Car :: struct {
	pos:    [2]f32,
	speedv: [2]f32,
	dirv:   [2]f32,
	speedl: f32,
	dira:   f32,
}

Game :: struct {
	state: State,
	frame: i32,
	car:   Car,
}

camy :: 140
g: Game

setPalette :: proc "c" (f: u32) {
	c :: proc "c" (r, g, b: u32) -> u32 {
		return r << 16 | g << 8 | b
	}
	l :: proc "c" (v0: u32, v1: u32, f: u32) -> u32 {
		return (v0 * f + v1 * (256 - f)) / 256
	}
	R :: 0x00
	G :: 0x09
	B :: 0x49
	w4.PALETTE[0] = c(R, G, B)
	w4.PALETTE[1] = c(l(R, 0x00, f), l(G, 0x27, f), l(B, 0x68, f))
	w4.PALETTE[2] = c(l(R, 0x7b, f), l(G, 0xb3, f), l(B, 0x1c, f))
	w4.PALETTE[3] = c(l(R, 0xff, f), l(G, 0x88, f), l(B, 0x63, f))
}

y2d :: proc "c" (y: f32) -> f32 {
	return 500.0 / (y - 42.0)
}

dirA2V :: proc "c" (a: f32) -> [2]f32 {
	ca, sa := math.sincos(a)
	return {ca, sa}
}

@(export)
start :: proc "c" () {
	//setPalette(0)
	setState(State.Main)
	g.car.pos = {16, 16}
	g.car.dira = 0
	g.car.dirv = dirA2V(g.car.dira)
}

setState :: proc "c" (s: State, f: i32 = 0) {
	g.frame = f
	g.state = s
}

sample :: proc "c" (pos: [2]f32) -> u8 {
	szi: int : 64
	szf: f32 : f32(szi)
	xf := pos[0]
	yf := pos[1]
	if (xf < 0 || yf < 0 || xf >= szf || yf >= szf) do return 1
	xi := int(xf)
	yi := int(yf)
	o := (yi * szi + xi) / 4
	px := track00[o]
	return 1 + ((px >> u32((3 - xi % 4) * 2)) & 3)
}

tile :: proc "c" (pos: [2]f32, d: f32, t: u8) -> u8 {
	return t
	//if (d > 20 || t != 2) do return t
	//np := pos * 8.0
	//x := i32(np[0]) % 8
	//y := i32(np[1]) % 8
	//return t - u8((x + y) & 1)
}

dot :: proc "c" (a: [2]f32, b: [2]f32) -> f32 {
	return a[0] * b[0] + a[1] * b[1]
}

update_car :: proc "c" (car: ^Car) {
	turn := car.speedl * 0.2
	speed :: 0.021
	if .LEFT in w4.GAMEPAD1^ do car.dira -= turn
	if .RIGHT in w4.GAMEPAD1^ do car.dira += turn
	if .A in w4.GAMEPAD1^ do car.speedv += speed * car.dirv
	if .B in w4.GAMEPAD1^ do car.speedv -= speed * car.dirv
	car.dirv = dirA2V(car.dira)
	car.speedv *= 0.95
	car.speedl = math.sqrt(dot(car.speedv, car.speedv))
	car.pos += car.speedv
}

mito_mode7 :: proc "c" (cp: [2]f32, dir: [2]f32) {
	nrm: [2]f32 = {dir[1], -dir[0]}
	dref := y2d(camy)
	for y := 50; y < 160; y += 1 {
		d0 := y2d(f32(y))
		d1 := 0.5 * d0
		pf := cp + (d0 - dref) * dir
		p0 := pf - d1 * nrm
		p1 := pf + d1 * nrm
		for x := 0; x < 160; x += 1 {
			p := p0 + (p1 - p0) * f32(x) / 160.0
			c := tile(p, d0, sample(p))
			w4.FRAMEBUFFER[(160 * y + x) / 4] |= u8(c << uint((x % 4) * 2))
		}
	}
}

@(export)
update :: proc "c" () {
	g.frame += 1
	update_car(&g.car)
	mito_mode7(g.car.pos, g.car.dirv)
	w4.rect(70, camy - 20, 20, 20)
}
