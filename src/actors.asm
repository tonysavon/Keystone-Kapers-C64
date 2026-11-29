.label OBJECT_NULL		= 0
.label OBJECT_CASE		= 1
.label OBJECT_GOLD		= 2
.label OBJECT_RADIO		= 3
.label OBJECT_BALL		= 4
.label OBJECT_TROLLEY	= 5
.label OBJECT_PLANE		= 6

//this doesn't have an ID. It's just the robber
robber:
{
		init:
				lda #2
				sta robberfloor
				lda #3
				sta robberroom
				lda #148
				sta robberxl
				lda #0
				sta robberxh
				sta robberframe
				sta robberxdir
				sta escaped
				
				rts
				
				
		update:
				lda escaped
				beq !active+
				rts
			!active:
				inc robberframe
				lda robberframe
				cmp #5*4
				bcc !choose_direction+
				lda #0
				sta robberframe

			!choose_direction:
				lda robberfloor
				cmp copfloor
				beq !same_floor+
				// The route upstairs alternates sides on successive floors.
				// If Kelly is above Harry, head toward the downstairs end.
				lda robberfloor
				bcc !upstairs+
				eor #1
			!upstairs:
				and #1
				jmp !move+

			!same_floor:
				lda robberroom
				cmp currentroom
				bne !run_away+
				lda robberxh
				lsr
				lda robberxl
				ror
				cmp copx
			!run_away:
				lda #0
				rol
				eor #1

			!move:
				sta robberxdir
				jsr move

				// Compensate for the longer C64 route so an idle chase can end in escape.
				lda robberframe
				bne !guard+
				lda escaped
				bne !guard_done+
				lda robberxdir
				jsr move
			!guard:
				lda escaped
				bne !guard_done+
				jmp escalator_guard
			!guard_done:
				rts
	move:
				beq !right+

				lda robberxl
				sec
				sbc #1
				sta robberxl
				lda robberxh
				sbc #0
				sta robberxh

				lsr
				lda robberxl
				ror
				ldx robberroom
				beq !left_end+
				cmp #12
				bcs !done+
				dec robberroom
				lda #<332
				sta robberxl
				lda #>332
				sta robberxh
				rts

			!left_end:
				cmp #3
				bcs !done+
				lda #0
				beq !change_floor+

			!right:
				inc robberxl
				bne !position+
				inc robberxh
			!position:
				lda robberxh
				lsr
				lda robberxl
				ror
				ldx robberroom
				cpx #7
				beq !right_end+
				cmp #328 / 2
				bcc !done+
				inc robberroom
				lda #8
				sta robberxl
				lda #0
				sta robberxh
				rts

			!right_end:
				cmp #338 / 2
				bcc !done+
				lda #1
				ldx robberfloor
				bne !change_floor+
				sta escaped
				rts

			!change_floor:
				sta robberxdir
				// The side Harry reached determines which floor it connects to.
				eor robberfloor
				lsr
				bcs !climb+
				lda robberfloor
				cmp #3
				beq !basement_end+
				inc robberfloor
				rts

			!basement_end:
				lda #<337
				sta robberxl
				lda #>337
				sta robberxh
				rts

			!climb:
				dec robberfloor
			!done:
				rts

		// Match Atari 2600 ($F1FE-$F238): entering an escalator room on Harry's floor warps/clamps him away.
		escalator_guard:
				lda robberroom
				cmp currentroom
				bne !done+
				cmp #0
				beq !room0+
				cmp #7
				beq !room7+
			!done:
				rts

			!room0:
				lda copfloor
				lsr
				bcs !r0_up+
				lda robberfloor
				cmp copfloor
				bne !done-
				inc robberfloor
				jmp !clamp_left+

			!r0_up:
				lda robberfloor
				cmp copfloor
				beq !r0_warp_up+
				clc
				adc #1
				cmp copfloor
				beq !clamp_right+
				rts
			!r0_warp_up:
				dec robberfloor
				jmp !set_right+

			!room7:
				lda copfloor
				cmp #1
				beq !r7_down+
				cmp #2
				beq !r7_up+
				rts

			!r7_down:
				lda robberfloor
				cmp #1
				bne !done-
				inc robberfloor
				jmp !clamp_right+

			!r7_up:
				lda robberfloor
				cmp #2
				beq !r7_warp_up+
				cmp #1
				beq !clamp_left+
				rts
			!r7_warp_up:
				dec robberfloor
			!set_left:
				lda #88
				sta robberxl
				lda #0
				sta robberxh
				rts

			!clamp_left:
				lda robberxh
				bne !set_left-
				lda robberxl
				cmp #89
				bcs !set_left-
				rts

			!set_right:
				lda #248
				sta robberxl
				lda #0
				sta robberxh
				rts

			!clamp_right:
				lda robberxh
				bne !done-
				lda robberxl
				cmp #248
				bcc !set_right-
				rts

escaped:
.byte 0

test_caught:
{

				lda robberfloor
				cmp copfloor
				beq !+
				
				lda #$00
				rts
				
			!:	
				lda robberroom
				cmp currentroom
				beq !+
			
				lda #$00
				rts
			!:	
		
				lda robberxh
				lsr
				lda robberxl
				ror
				
				clc
				adc #8
				cmp copx
				bcc !nohit+
				sec
				sbc #20
				cmp copx
				bcs !nohit+
				//hit
				lda #1
				rts
				
			!nohit:
				lda #0
				rts	
				
				
					
			
}						

robberframe:
		.byte 0				
}


loot:
{
	init:
				ldy #3
			!floor:
				lda random_.random,y
				and #7
				tax
				lda candidate_rooms,x
				sta room,y
				lda #0
				sta collected,y
				dey
				bpl !floor-
				rts

	deploy:
				ldy #0
			!floor:
				lda room,y
				cmp currentroom
				bne !next+
				lda collected,y
				bne !next+

				// There is one sprite group per floor, so loot takes this slot.
				jsr clear_object
				lda kind,y
				jsr deploy_object

			!next:
				iny
				cpy #4
				bcc !floor-
				rts

	candidate_rooms:
	.byte 6, 6, 5, 4, 4, 2, 1, 1
	kind:
	.byte OBJECT_GOLD, OBJECT_CASE, OBJECT_GOLD, OBJECT_CASE
	room:
	.fill 4, 0
	collected:
	.fill 4, 0
}

clear_object:
{
				lda #0
				sta object_list.type,y
				sta object_list.num,y
				ldx timesstride,y
				
				lda #[empty_sprite & $3fff] / 64
				sta sprf,x
				sta sprf + 1,x
				sta sprf + 2,x
				
				lda #0
				sta spry,x
				sta spry + 1,x
				sta spry + 2,x
				sta sprxh,x
				sta sprxh + 1,x
				sta sprxh + 2,x
				rts
}

//deploys an object. Load y with floor (0-3), accumulator with type
//the x position will be assigned taking into account the gamelevel number, player position. 
//multiple objects will be deployed and num updated accordingly, depending on the gamelevel number.
//each level can only have one type of object (although this ovrengineered engine could handle multiple object typs on the same floot 
deploy_object: 
{
				
				sty savey + 1
				
				ldx timesstride,y
				// now contains the idx of the object on that floor, in a way that addressing sprxl,x targets the right sprites
		
				sta object_list.type,y
				
				//now position it (them) according to object type
				cmp #OBJECT_CASE
				bne !tobj+				
				
				lda #[case_sprite & $3fff] / 64
				sta sprf,x
				
				lda #8
				sta sprc,x
				
			!opt:	
				lda #1
				sta object_list.num,y
				
				lda #160 + 12
				sta sprxl,x
				
				lda environment.elevator_y - 1,y
				sta spry,x	
					
				jmp !next+
					
			!tobj:	
				
				cmp #OBJECT_GOLD
				bne !tobj+
				
				lda #[gold_sprite & $3fff] / 64
				sta sprf,x
				
				lda #7
				sta sprc,x
				
				jmp !opt-
			
			!tobj:	
				
				cmp #OBJECT_RADIO
				bne !tobj+
		
				lda #1
				sta sprc,x
					
				//if level < 6: one radio, 6-9: two radios, >= 10: three radios, unless it's room 3 (two radios)
				
				lda gamelevel
				cmp #6
				bcc !oneradio+
				cmp #10
				bcc !tworadios+
				
			!threeradios:
				lda currentroom
				cmp #3
				beq !tworadios+
			
				lda #160 + 12 - 64
				sta sprxl,x
				lda #160 + 12
				sta sprxl + 1,x
				lda #160 + 12 + 64
				sta sprxl + 2,x
				
				lda environment.elevator_y - 1,y
				sta spry,x
				sta spry + 1,x
				sta spry + 2,x
				
				lda #3
				sta object_list.num,y
				jmp !next+	
			
			!tworadios:
				lda #160 + 12 - 64
				sta sprxl,x
				lda #160 + 12 + 64
				sta sprxl + 1,x
				
				lda environment.elevator_y - 1,y
				sta spry,x
				sta spry + 1,x
				
				lda #2
				sta object_list.num,y
				jmp !next+	
			
			!oneradio:

		
				jmp !opt-
				
				
			!tobj:
				cmp #OBJECT_BALL
				bne !tobj+
				
				lda #1
				sta object_list.num,y
				lda #0
				sta environment.ball_phase,y
				
				lda #32
				sta sprxl,x
				
				//place the ball on the opposite side of the screen with respect to the player
				lda #0	
				bit copx
				bmi !right+
				
				lda #1
			!right:	
				sta sprxh,x
				sta object_list.dir,y
				
				lda #2
				sta sprc,x
				
				lda environment.elevator_y - 1,y
				sta spry,x
				
				jmp !skp+
				
	
			
			!skp:	
				//balls come in pairs when level >= 9
				lda gamelevel
				cmp #9
				bcs !pair+
				jmp !next+
				
			!pair:	
				//add an additional ball spaced 128px from the first
				
				lda #160
				sta sprxl + 1,x
				
				lda #2
				sta object_list.num,y
				jmp !next+
				
		!tobj:
				cmp #OBJECT_TROLLEY
				beq !tro+
				jmp !tobj+
			!tro:
				//it's trolley/
				
				lda #1
				sta sprc,x
				
				lda gamelevel
				cmp #7
				bcs !skp+
				// < 7
				lda #2
				sta object_list.speed,y
				lda #1
				sta object_list.num,y
				jmp !dir+
			!skp:	
				cmp #11
				bcs !skp+
				//7<=l<11
				lda #4
				sta object_list.speed,y
				lda #1
				sta object_list.num,y
				jmp !dir+
			!skp:	
				//l>=11: 2 trolleys at speed 2 (1 in elevator room)
				lda #2
				sta object_list.speed,y
				sta object_list.num,y
				lda currentroom
				cmp #ELEVATOR_ROOM
				bne !dir+
				lda #1
				sta object_list.num,y
			!dir:
				bit copx
				bmi !right+
			!left:
			
				lda #1
				sta object_list.dir,y
				
				lda #<[320 - 32]
				sta sprxl,x
				lda #>[320 - 32]
				sta sprxh,x
				
				lda object_list.num,y
				cmp #2
				bcs !l2+
				jmp !next+
				!l2:
				lda #<[320 - 32 - 128]
				sta sprxl + 1,x
				lda #>[320 - 32 - 128]
				sta sprxh + 1,x
				jmp !next+
					
			!right:
				lda #0
				sta object_list.dir,y
				
				lda #56
				sta sprxl,x
				lda #0
				sta sprxh,x
				
				lda object_list.num,y
				cmp #2
				bcs !r2+
				jmp !next+
				!r2:
				lda #56 + 128
				sta sprxl + 1,x
				lda #0
				sta sprxh + 1,x
				jmp !next+
				
	
		!tobj:		
				//then it's a plane!
				sta object_list.type,y
				lda #1
				sta object_list.num,y //always one plane
				lda #7
				sta sprc,x
				
				lda gamelevel
				cmp #8
				bcs !skp+ 
				lda #2
				sta object_list.speed,y
				jmp !dir+
			!skp:
				cmp #12
				bcs !skp+
				lda #4
				sta object_list.speed,y
				jmp !dir+
			!skp:
				cmp #16
				bcs !skp+
				lda #6
				sta object_list.speed,y
				jmp !dir+
			!skp:	
				lda #8
				sta object_list.speed,y
						
			!dir:
				bit copx
				bmi !right+
			!left:
				lda #<[320-24]
				sta sprxl,x
				lda #>[320-24]
				sta sprxh,x
				lda #1
				sta object_list.dir,y
				jmp !next+	
				
			!right:
				lda #48
				sta sprxl,x
				lda #0
				sta sprxh,x
				sta object_list.dir,y
				jmp !next+
				
				
		!next:		
				
		savey:	ldy #0
				rts
				
			
}


.const BALL_LOW_PERIOD = 83
.const BALL_HIGH_PERIOD = 109

balljumppath:
.fill BALL_LOW_PERIOD, 10 * sin(PI * i / BALL_LOW_PERIOD) - 4
balljumppath_hi:
.fill BALL_HIGH_PERIOD, 21 * sqrt(sin(PI * i / BALL_HIGH_PERIOD)) - 4

timesstride:
.fill 4, STRIDE * i
//not all objects use all the properties	

object_list:
{
		type:
		.fill 4,0
		dir:
		.fill 4,0
		speed:
		.fill 4,0
		num:
		.fill 4,0
}
end_object_list:

