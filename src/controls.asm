controls:
{

				lda $dc00
				
				jsr readjoy
				lda #$00
				rol
				sta fire
		
				
				//if it's on escalator, we can't control!
				lda #STATUS_ESCALATOR
				bit cop.status
				beq !check_jump+
				jmp !done+
			!check_jump:
				lda #STATUS_JUMPING
				bit cop.status
				beq !ok+
				// Allow 2-frame grace window for a standing jump to pick up left/right direction.
				lda #STATUS_MOVING
				bit cop.status
				bne !jump_locked+
				lda cop.jumpclock
				cmp #3
				bcs !jump_locked+
				cpx #1
				beq !jump_right+
				cpx #$ff
				bne !jump_locked+
				lda cop.status
				ora #STATUS_DIRECTION | STATUS_MOVING
				sta cop.status
				jmp !done+
			!jump_right:
				lda cop.status
				and #[$ff - STATUS_DIRECTION]
				ora #STATUS_MOVING
				sta cop.status
			!jump_locked:
				jmp !done+
			!ok:			
			
				//if it's in elevator, the only thing we can control is coming out of it
				lda #STATUS_ELEVATOR
				bit cop.status
				beq !noelevator+
				cpy #1
				beq !testexit+
				jmp !done+
			!testexit:	
				//right time?
				lda environment.elevator_clock
				cmp #ELEVATOR_OPEN_TICK
				bcc !noexit+
				
				cmp #ELEVATOR_CLOSE_TICK
				bcs !noexit+
				
				lda cop.status
				and #[$ff - STATUS_ELEVATOR]
				sta cop.status
				
				lda #$00
				sta $d01b
				sta prioritylevel0 + 1
				sta prioritylevel1 + 1
				sta prioritylevel2 + 1
				
			!noexit:
				jmp !done+		
			
			!noelevator:
				lda cop.status
				and #[$ff - STATUS_DUCKING]
				sta cop.status

				//check if we can enter elevator (requires pure Up, not diagonal)
				cpy #$ff
				bne !test_duck+
				cpx #0
				bne !testx+
				
				lda currentroom
				cmp #ELEVATOR_ROOM
				bne !testx+
				
				ldy environment.elevator_level
				lda copy
				cmp environment.elevator_y,y //are we at the right level?
				bne !testx+
			
				//right time?
				lda environment.elevator_clock
				cmp #ELEVATOR_OPEN_TICK
				bcc !testx+
				
				cmp #ELEVATOR_CLOSE_TICK
				bcs !testx+
				
				//right position?
				lda copx
				cmp #$aa / 2
				bcc !testx+
				cmp #$b0 / 2
				bcs !testx+
				
				//enter elevator!
				lda cop.status
				and #STATUS_DIRECTION //only preserve the direction flag
				ora #STATUS_ELEVATOR
				sta cop.status
				
				lda #$ac / 2
				sta copx
				
				lda #%11000000
				sta $d01b
				sta prioritylevel0 + 1
				sta prioritylevel1 + 1
				sta prioritylevel2 + 1
				
				jmp !done+

		!test_duck:
				cpy #$01
				bne !testx+
				
				//wants to duck
				lda cop.status
				ora #STATUS_DUCKING
				sta cop.status
				
				
			!testx:	
				cpx #1
				beq !wantsright+
				cpx #$ff
				beq !wantsleft+
				
				 
				//horizontally still
				lda cop.status
				and #($ff - STATUS_MOVING)
				sta cop.status
		
				jmp !next+
				
		!wantsright:
				lda cop.status
				and #($ff - STATUS_DIRECTION)
				sta cop.status
				and #STATUS_MOVING
				bne !skp+
				
				lda #0
				sta cop.walkframe
			!skp:
				lda cop.status
				ora #STATUS_MOVING
				sta cop.status	 		
			
				jmp !next+

		!wantsleft:
				lda cop.status
				ora #STATUS_DIRECTION
				sta cop.status
				and #STATUS_MOVING
				bne !skp+
				
				lda #0
				sta cop.walkframe
			!skp:
				lda cop.status
				ora #STATUS_MOVING
				sta cop.status
				 		
			
				jmp !next+				
				
		!next:
		
				lda fire
				bne !next+
			
				lda #STATUS_JUMPING | STATUS_DUCKING | STATUS_ELEVATOR | STATUS_ESCALATOR
				bit cop.status
				bne !next+
					
				lda #STATUS_JUMPING
				ora cop.status
				sta cop.status
				
				lda #0
				sta cop.jumpclock
				
				:sfx(SFX_JUMP)
				
				jmp !next+
				
		!next:		
		!done:	
				rts		

fire:
.byte 0
}
			

readjoy:
{
		
		djrrb:	ldy #0        
				ldx #0       
				lsr           
				bcs djr0      
				dey          
		djr0:	lsr           
				bcs djr1      
				iny           
		djr1:	lsr           
				bcs djr2      
				dex           
		djr2:	lsr           
				bcs djr3      
				inx           
		djr3:	lsr           
				rts
}					