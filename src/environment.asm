environment:
{

	update:
	{
				dec elevator_qtick
				bmi !qtick_wrap+
				jmp !next+
			!qtick_wrap:
				lda #ELEVATOR_TICK_FRAMES - 1
				sta elevator_qtick

				inc elevator_clock
				lda elevator_clock
				cmp #ELEVATOR_OPEN_START
				bne !check_depart+

				// Wait for any floor hazard to clear the screen edge before opening doors.
				lda currentroom
				cmp #ELEVATOR_ROOM
				bne !to_next+
				ldy elevator_level
				iny
				lda object_list.type,y
				cmp #OBJECT_BALL
				bcc !to_next+
				ldx timesstride,y
				lda sprxh,x
				bne !hold_open+
				lda sprxl,x
				cmp #24
				bcc !do_pause+
			!hold_open:
				dec elevator_clock
				lda #0
				sta elevator_qtick
			!to_next:
				jmp !next+
			!do_pause:
				jsr pause_elevator_hazard
				jmp !next+

			!check_depart:
				ldx #ELEVATOR_STOP_TICKS
				lda currentroom
				cmp #ELEVATOR_ROOM
				beq !got_stop+
				ldx #ELEVATOR_STOP_TICKS_OUTSIDE
			!got_stop:
				cpx elevator_clock
				beq !do_depart+
				bcs !to_next-
			!do_depart:
				ldx elevator_level
				bne !not_top+
				ldy #1
				jmp !have_next+
			!not_top:
				cpx #2
				bne !mid_level+
				ldy #1
				jmp !have_next+
			!mid_level:
				ldy #0
				lda elevator_dir
				bne !have_next+
				ldy #2
			!have_next:
				// Hold departure while Harry is on the destination floor in the lift room.
				lda currentroom
				cmp #ELEVATOR_ROOM
				bne !depart+
				cmp robberroom
				bne !depart+
				iny
				cpy robberfloor
				bne !depart+
				dec elevator_clock
				jmp !next+

			!depart:
				jsr resume_elevator_hazard
				lda #0	
				sta elevator_clock
	
				:sfx(SFX_LIFT)
				
				lda elevator_level
				bne !skp+
				inc elevator_level
				jmp !next+
			!skp:
				cmp #2
				bne !skp+
				dec elevator_level
				jmp !next+	
			!skp:	 
				lda elevator_dir
				beq !godown+
				dec elevator_level
				jmp !eorandexit+
			!godown:
				inc elevator_level
			!eorandexit:
				eor #1
				sta elevator_dir
				jmp !next+
				
	!next:	
				
	
	roomcode:	jsr the_rts
	
				lda freeze.stun_frames
				beq !move_actors+
				rts
			!move_actors:
				//move all the actors
				
				ldy #0 //loops on floors
			!objloop:
				ldx timesstride,y	
				lda object_list.type,y
				
				cmp #OBJECT_RADIO 
				bcs !skp+
				jmp !nextfloor+ //gold and case don't move
			!skp:	
				bne !tobj+	
				
				//it's one or more radios
				txa
				clc
				adc object_list.num,y
				sta p0tmp
				
				lda clock
				lsr
				lsr
				lsr
				anc #1
				adc #[radio_sprites & $3fff] / 64
				
			!:	
				sta sprf,x	 
				inx
				cpx p0tmp
				bne !-
				
				jmp !nextfloor+
				
			!tobj:	
				cmp #OBJECT_BALL
				bne !tobj+
			
				jsr move_balls
				jmp !nextfloor+
				
			!tobj:
				cmp #OBJECT_PLANE
				bne !tobj+
				
				//It's a bird. It's a plane. IT'S SUPERMA... no, it's a plane.
				jsr move_plane		
				jmp !nextfloor+
					
			!tobj:
				//it can only be a trolley	
				jsr move_trolley
				
			!nextfloor:
				iny
				cpy #4
				beq !done+
				jmp !objloop-
			
			!done:		
				rts
	
			
	}		

	
	move_trolley:
	{
	
				txa
				clc
				adc object_list.num,y
				sta p0tmp

				lda object_list.speed,y
				sta p0tmp + 1	//store it here, because we can't do adc addr,y
		!obl:
				lda environment.elevator_y -1,y
				sta spry,x
		
				
				lda clock
				lsr
				lsr
				anc #1
				adc #[trolley_sprites & $3fff] / 64
				sta sprf,x
				
				lda object_list.dir,y
				beq !skp+
				
				lda sprf,x
				adc #2
				sta sprf,x
				
			!skp:
		
				
				lda object_list.dir,y
				beq !right+
			
				
			!left:
				lda sprxl,x
				sec
				sbc p0tmp + 1
				sta sprxl,x
				lda sprxh,x
				sbc #0
				sta sprxh,x
				bcs !done+
				lda #<[320 + 24]
				sta sprxl,x
				lda #>[320 + 24]
				sta sprxh,x
				jmp !done+
				
			!right:
				lda sprxl,x
				clc
				adc p0tmp + 1
				sta sprxl,x
				lda sprxh,x
				adc #0
				sta sprxh,x
				lsr
				lda sprxl,x
				ror
				cmp #[320 + 48] / 2
				bcc !done+ 
				lda #0
				sta sprxl,x
				sta sprxh,x
			!done:
				
				inx
				cpx p0tmp
				bne !obl-		
				rts
				
	}
	
	move_plane:
	{
	
				lda object_list.speed,y
				sta p0tmp + 1	//store it here, because we can't do adc addr,y

				lda environment.elevator_y -1,y
				sec
				sbc #5
				sta spry,x
				
			!anim:	
			
				lda plane_frame
				clc
				adc #1
				cmp #6
				bcc !skp+
				lda #0
			!skp:	
				sta plane_frame
				lsr
				clc
				adc #[plane_sprites & $3fff] / 64
				sta sprf,x
				lda object_list.dir,y
				beq !skp+
				lda sprf,x
				clc
				adc #3
				sta sprf,x
			!skp:		
			move:	
					
				lda object_list.dir,y
				beq !right+
			
				
			!left:
				lda sprxl,x
				sec
				sbc p0tmp + 1
				sta sprxl,x
				lda sprxh,x
				sbc #0
				sta sprxh,x
				bcs !next+
				lda #<[320 + 24]
				sta sprxl,x
				lda #>[320 + 24]
				sta sprxh,x
				jmp !next+
				
			!right:
				lda sprxl,x
				clc
				adc p0tmp + 1
				sta sprxl,x
				lda sprxh,x
				adc #0
				sta sprxh,x
				lsr
				lda sprxl,x
				ror
				cmp #[320 + 48] / 2
				bcc !next+ 
				lda #0
				sta sprxl,x
				sta sprxh,x
			!next:
			
				cpy copfloor
				bne !done+
				
				sty svy+1
			
				lda p0tmp + 1 //this is the speed 
				
				sec
				sbc #1
				lsr
				eor #$ff
				sta p0tmp + 1 //this mask now is a rounding mask
				
					
				lda sprxh,x
				lsr
				lda sprxl,x
				ror
				and p0tmp + 1
				sta cp + 1
				lda copx
				and p0tmp + 1
			cp: cmp #$00
				bne !done+
			
				:sfx(SFX_PLANE)
		svy:	ldy #0
			
			!done:
				rts
	plane_frame:
	.byte 0				
	}
	
	move_balls:
	{
				lda ball_phase,y
				clc
				adc #1
				sta p0tmp + 3
				lda #BALL_LOW_PERIOD
				ldx gamelevel
				cpx #5
				bcc !check_wrap+
				cpx #9
				bcc !use_high+
				cpx #13
				bcc !check_wrap+
			!use_high:
				lda #BALL_HIGH_PERIOD
			!check_wrap:
				cmp p0tmp + 3
				bne !no_wrap+
				lda #0
				sta ball_phase,y
				sty p0tmp + 2
				:sfx(SFX_BALLBOUNCE)
				ldy p0tmp + 2
				jmp !phase_done+
			!no_wrap:
				lda p0tmp + 3
				sta ball_phase,y
			!phase_done:
				ldx timesstride,y
				txa
				clc
				adc object_list.num,y
				sta p0tmp
				
				lda object_list.dir,y
				beq !right+
				
			!left:
				lda sprxl,x
				sec
				sbc #1
				sta sprxl,x
				lda sprxh,x
				sbc #0
				sta sprxh,x
				bpl !nound+
				
				lda #>[320 + 24]
				sta sprxh,x
				lda #<[320 + 24]
				sta sprxl,x
				
			!nound:	
			
				jsr update_ball_y_and_f
							
				inx
				cpx p0tmp
				bne !left-
				
				rts
				
			!right:
				inc sprxl,x
				bne !skp+
				inc sprxh,x
			!skp:
				lda sprxh,x
				lsr
				lda sprxl,x
				ror
				cmp #[320 + 24] / 2
				bcc !noov+
			
				lda #0
				sta sprxl,x
				sta sprxh,x
			
			!noov:
				
				jsr update_ball_y_and_f
			
				inx
				cpx p0tmp
				bne !right-
				rts
	}
	
	update_ball_y_and_f:
	{
				stx p0tmp + 1 //savex
				ldx ball_phase,y
				lda gamelevel
				cmp #5
				bcc !low_bounce+
				cmp #9
				bcc !high_bounce+
				cmp #13
				bcc !low_bounce+
			!high_bounce:
				lda balljumppath_hi,x
				jmp !apply_y+
			!low_bounce:
				lda balljumppath,x
			!apply_y:
				sta p0tmp + 2
				ldx p0tmp + 1
				lda environment.elevator_y - 1,y
			
				sec 
				sbc p0tmp + 2
				sta spry,x
			
				lda sprxl,x
				lsr
				lsr
				anc #3
				adc #[ball_sprites & $3fff] / 64 
				sta sprf,x
			
				lda p0tmp + 2
				cmp #8
				bmi !skp+
			
				lda sprf,x
				clc
				adc #4
				sta sprf,x
				lda spry,x
				clc
				adc #10
				sta spry,x
						
			!skp:
				rts
	}
	
	
.byte 120 - 32 //this is like floor -1, that is the rooftop
elevator_y:
.byte 120,120 + 32, 120 + 64	
	
// Start on the bottom floor going up and keep the lift phase across chases and new games.
elevator_dir:
.byte 1 // 1 = up, 0 = down
elevator_level:
.byte 2
elevator_qtick:
.byte ELEVATOR_TICK_FRAMES - 1
elevator_clock:
.byte 0

escalator_clock:
.byte 0

ball_phase:
.fill 4, 0
elevator_paused_floor:
.byte 0
elevator_saved_type:
.byte 0

	pause_elevator_hazard:
	{
				lda elevator_paused_floor
				bne !done+
				ldy elevator_level
				iny
				lda object_list.type,y
				cmp #OBJECT_BALL
				bcc !done+
				sty elevator_paused_floor
				sta elevator_saved_type
				jsr clear_object
			!done:
				rts
	}

	resume_elevator_hazard:
	{
				lda currentroom
				cmp #ELEVATOR_ROOM
				bne !clear_only+
				ldy elevator_paused_floor
				beq !done+
				lda elevator_saved_type
				ldx #0
				stx elevator_paused_floor
				stx elevator_saved_type
				jmp deploy_object
			!clear_only:
				lda #0
				sta elevator_paused_floor
				sta elevator_saved_type
			!done:
				rts
	}


.var inittbl = List().add(
				roomcode0.init,
				roomcode1.init,
				roomcode2.init,
				roomcode3.init,
				roomcode4.init,
				roomcode5.init,
				roomcode6.init,
				roomcode7.init
				)
inittable:
	.lohifill 8 , inittbl.get(i)
	
.var jmptbl = List().add(
				roomcode0.update,
				roomcode1.update,
				roomcode2.update,
				roomcode3.update,
				roomcode4.update,
				roomcode5.update,
				roomcode6.update,
				roomcode7.update
				)
jumptable:
	.lohifill 8 , jmptbl.get(i)

		
	
		the_rts:
				rts

	
// Specific room code. Each room has an init function, which is called once when the cop enters the room
// and an update function which is called once per frame				
				
				
	//we check if we can board the escalator here, because, unlike the elevator, the ecalator is only "alive" when the room is on display
	roomcode0:
	{
		init:
				lda #0
				sta escalator_clock
	
				lda #[house_sprites & $3fff] / 64
				sta sprf0 + 0
				lda #[house_sprites & $3fff] / 64 + 1
				sta sprf0 + 1
				lda #[house_sprites & $3fff] / 64 + 2
				sta sprf0 + 2
				lda #[house_sprites & $3fff] / 64 + 3
				sta sprf0 + 3
				
				lda #4
				sta object_list.num
				
				
				lda #160
				sta sprxl0 + 0
				sta sprxl0 + 2
				
				lda #160 + 24
				sta sprxl0 + 1
				sta sprxl0 + 3
				
				lda #0
				sta sprxh0 + 0
				sta sprxh0 + 1
				sta sprxh0 + 2
				sta sprxh0 + 3
				
				lda #2
				sta sprc0 + 0
				
				
				lda #69 + 8
				sta spry0 + 0
				sta spry0 + 1
				lda #69 + 21
				sta spry0 + 2
				sta spry0 + 3
				
				rts
				
		update:
				//if player is on escalator, let's move him
				lda #STATUS_ESCALATOR
				bit cop.status
				beq !next+
	
				lda escalator_clock
				and #3
				bne !skp+
	
				dec copy
				dec copx
			!skp:	
				lda escalator_clock
				bne !next+
				
				lda cop.status
				and #[$ff - STATUS_ESCALATOR]
				sta cop.status
				
				dec copfloor
				
				ldx copfloor
				lda elevator_y - 1,x
				sta copy
				
				

			!next:
	
				//move the escalator chars
				lda escalator_clock
			
				and #%00001100 
				tax
				
				.for (var c = 0; c < 3; c++)
				{
					lda escalator_map_left + c,x
					.for (var i = 0; i < 3; i++)
					{
						sta $4400 + 18 + c + i * 2 + (16 + i) * 40
						sta $4400 + 18 + c + i * 2 + (08 + i) * 40
					}
				
				}
				
				//if the cop is not already on the escalator
				lda #STATUS_ESCALATOR
				bit cop.status
				bne !alreadyescalator+
				
				lda copx
				cmp #$dc/2
				bcs !noescalator+
				lda copfloor
				beq !noescalator+
				cmp #2
				beq !noescalator+
			
			
				
				
				lda #$dc/2
				ldx cop.jumpclock
				sec
				sbc cop.jumppath,x
				cmp copx
				bcc !noescalator+
			
				//on the escalator we go!
					
				lda copy
				sec
				sbc cop.jumppath,x
				sta copy
				
				lda cop.jumppath,x
				asl
				asl
				sta escalator_clock
				
				lda #0
				sta cop.jumpclock
				
				lda cop.status
				and #[$ff - STATUS_JUMPING - STATUS_MOVING]
				ora #STATUS_ESCALATOR
				sta cop.status
				
			!noescalator:	
			!alreadyescalator:
			
				lda escalator_clock
				clc
				adc #1
				and #127
				sta escalator_clock
			
				rts
				
	}			
	
	
	roomcode1:
	{
		init:
				lda gamelevel
				cmp #2
				bcc !done+
				
				lda #OBJECT_RADIO
				ldy #0
				jsr deploy_object
				lda #OBJECT_RADIO
				ldy #1
				jsr deploy_object
				
				lda gamelevel
				cmp #3
				bcc !done+
				
				lda #OBJECT_TROLLEY
				ldy #3
				jsr deploy_object
				
				lda gamelevel
				cmp #4
				bcc !done+
				
				lda #OBJECT_PLANE
				ldy #2
				jsr deploy_object
				
			!done:	
				rts
		update:
				rts
		
	}
	
	
	//columns on level 0 and 2
	roomcode2:
	{
		init:
				lda #OBJECT_BALL
				ldy #3
				jsr deploy_object

				lda gamelevel
				cmp #2
				bcc !done+

				lda #OBJECT_RADIO
				ldy #0
				jsr deploy_object

				lda gamelevel
				cmp #3
				bcc !done+

				lda #OBJECT_TROLLEY
				ldy #2
				jsr deploy_object

				lda gamelevel
				cmp #4
				bcc !done+

				lda #OBJECT_PLANE
				ldy #1
				jsr deploy_object

			!done:
				rts
		update:
				rts
				
	}
	
	//elevator room						
	roomcode3:
	{
		init:	
				ldx gamelevel
				cpx #3
				bcc !done+
				
				lda #OBJECT_TROLLEY
				ldy #0
				jsr deploy_object
				
				lda #OBJECT_TROLLEY
				ldy #1
				jsr deploy_object

				lda #OBJECT_TROLLEY
				ldy #3
				jsr deploy_object
						
				ldx gamelevel
				cpx #4
				bcc !check_pause+
				
				lda #OBJECT_PLANE
				ldy #2
				jsr deploy_object
			!check_pause:
				lda elevator_clock
				cmp #ELEVATOR_OPEN_START
				bcc !done+
				jsr pause_elevator_hazard
			!done:		
				rts
	
		update:
				lda #<[$4400 + 8 * 40 + 19]
				sta p0tmp
				lda #>[$4400 + 8 * 40 + 19]
				sta p0tmp + 1
				
				
				lda #0
				sta p0tmp + 2 //counter on levels
				
			!l:	
				ldx elevator_level
				cpx p0tmp + 2
				beq !skp+
				ldx #0 //door closed
				jsr drawelevatordoor
				jmp !next+
				
			!skp:	
				lda elevator_clock
				
				cmp #ELEVATOR_OPEN_START
				bcc !closed+

				cmp #ELEVATOR_OPEN_TICK
				bcc !opening+	
				
				cmp #ELEVATOR_CLOSE_TICK
				bne !skp+
				
				lda elevator_qtick
				cmp #ELEVATOR_TICK_FRAMES - 1
				bne !no_door_sfx+
				:sfx(SFX_DOOR)
			!no_door_sfx:
				lda elevator_clock
				jmp !closing+
			!skp:			
				
				bcc !open+ 
				
			!closing:
				lda #ELEVATOR_STOP_TICKS
				sec
				sbc elevator_clock
				cmp #4
				bcc !ok+
			!closed:
				ldx #0
				jsr drawelevatordoor
				jmp !next+	
				
			!ok:	
				asl
				tax
				jsr drawelevatordoor
				jmp !next+
				
			!open:
				ldx #8
				jsr drawelevatordoor
				jmp !next+
					
			!opening:
				sec
				sbc #ELEVATOR_OPEN_START - 1
				asl
				tax
				jsr drawelevatordoor
		!next:
				lda p0tmp
				clc
				adc #<[4 * 40]
				sta p0tmp
				lda p0tmp + 1
				adc #>[4 * 40]
				sta p0tmp + 1
		
				inc p0tmp + 2
				lda p0tmp + 2
				cmp #3
				bne !l-
											
				
		!next:
		
				//draw the top dial and level arrows
				lda elevator_level
				asl
				asl
				tay
				
				ldx elevator_level
				lda elevator_clock
				cmp #6
				bcs !ok+
				
				//it's in an intermediate stage just after arriving on a new level
				cpx #0
				bne !skp+
				
				ldy #2
				jmp !ok+
		!skp:	cpx #2
				bne !skp+
				
				ldy #6
				jmp !ok+
				
		!skp:		
				//central so it depends on which floor we arrived from
				ldy #2
				lda elevator_dir
				beq !ok+
				ldy #6

			!ok:	
				lda dial_map,y
				sta $4400 + 6 * 40 + 19
				iny
				lda dial_map,y
				sta $4400 + 6 * 40 + 20
				
		
				//if the hero is in elevator mode, move it accordingly
				lda cop.status
				and #STATUS_ELEVATOR
				beq !skp+
				
				ldx elevator_level
				lda elevator_y,x
				sta copy
				
				inx
				stx copfloor
				
		!skp:
		
		!next:	
				
				
				
				lda elevator_clock
				lsr
				anc #1
				adc #1
				tax		//white or red
				ldy #1	//white
				
				lda elevator_dir
				bne !arrdown+
				
				txa
				tay
				ldx	#1		
					
			!arrdown:	
				stx $d800 + 21 + 40 * 9
				stx $d800 + 21 + 40 * 13
				stx $d800 + 21 + 40 * 17	
				sty $d800 + 18 + 40 * 9
				sty $d800 + 18 + 40 * 13
				sty $d800 + 18 + 40 * 17
						
			!next:
				rts
				
				//load x with the frame number times 2 (0-4)
				//assumes (p0tmp) contains the screen address of the elevator
				
		drawelevatordoor:
				ldy #0
				lda elevator_map,x
				sta (p0tmp),y
				lda elevator_map + 1,x
				iny
				sta (p0tmp),y
				
				ldy #40
				lda elevator_map + 10,x
				sta (p0tmp),y
				lda elevator_map + 10 + 1,x
				iny
				sta (p0tmp),y
								
				ldy #80
				lda elevator_map + 20,x
				sta (p0tmp),y
				lda elevator_map + 20 + 1,x
				iny
				sta (p0tmp),y
				
				rts 		
	}
	
	
	//plants on level1
	roomcode4:
	{
		init:
				lda #OBJECT_BALL
				ldy #1
				jsr deploy_object
				
				ldx gamelevel
				cpx #2
				bcc !done+
				
				lda #OBJECT_RADIO
				ldy #2
				jsr deploy_object
				
				ldx gamelevel
				cpx #3
				bcc !done+
				
				lda #OBJECT_TROLLEY
				ldy #0
				jsr deploy_object
				
				ldx gamelevel
				cpx #4
				bcc !done+
				
				lda #OBJECT_PLANE
				ldy #3
				jsr deploy_object
					
			!done:		
				rts
				
		update:
				rts
				
	}
	
	
	roomcode5:
	{
		init:
				jmp roomcode1.init

		update:
				rts
	}
	
	
	
	roomcode6:
	{
		init:
				ldy #3
				lda #OBJECT_BALL
				jsr deploy_object
				
				lda gamelevel
				cmp #3
				bcc !skp+
				lda #OBJECT_TROLLEY
				ldy #2
				jsr deploy_object
			
			
				lda gamelevel
			!skp:
				cmp #4
				bcc !skp+
				lda #OBJECT_PLANE
				ldy #1
				jsr deploy_object	
			
				lda gamelevel
			!skp:	
				cmp #2
				bcc !done+
				
				lda #OBJECT_RADIO
				ldy #0
				jsr deploy_object

			!done:	
				rts
		update:
				rts
	}
	
	//this room has the right escalator
	roomcode7:
	{
		init:
				lda #0
				sta escalator_clock

				rts
				
		update:
				//if player is on escalator, let's move him
				lda #STATUS_ESCALATOR
				bit cop.status
				beq !next+
	
				lda escalator_clock
				and #3
				bne !skp+
	
				dec copy
				inc copx
			!skp:	
				lda escalator_clock
				bne !next+
				
				lda cop.status
				and #[$ff - STATUS_ESCALATOR]
				sta cop.status
			
				dec copfloor
				
				ldx copfloor
				lda elevator_y - 1,x
				sta copy
				
			!next:
	
				//move the escalator chars
				lda escalator_clock
			
				and #%00001100 
				tax
				
				.for (var c = 0; c < 3; c++)
				{
					lda escalator_map_right + c,x
					.for (var i = 0; i < 3; i++)
					{
						sta $4400 + 19 + c - i * 2 + (12 + i) * 40
						
					}
				
				}
				
				//if the cop is not already on the escalator
				lda #STATUS_ESCALATOR
				bit cop.status
				bne !alreadyescalator+
				
				lda copx
				cmp #$7e/2
				bcc !noescalator+
				lda copfloor
				cmp #2
				bne !noescalator+
			
				ldx cop.jumpclock
				lda cop.jumppath,x
				clc
				adc #$7e/2
				cmp copx
				bcs !noescalator+
			
				//on the escalator we go!
					
				lda copy
				sec
				sbc cop.jumppath,x
				sta copy
				
				lda cop.jumppath,x
				asl
				asl
				sta escalator_clock
				
				lda #0
				sta cop.jumpclock
				
				lda cop.status
				and #[$ff - STATUS_JUMPING - STATUS_MOVING]
				ora #STATUS_ESCALATOR
				sta cop.status
			
			!noescalator:	
			!alreadyescalator:
			
				lda escalator_clock
				clc
				adc #1
				and #127
				sta escalator_clock
			
				rts
				
	}
	

}

