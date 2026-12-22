-- MAME 0.289 kof99 MVS euro. Controlled lab reproduction, NOT an unassisted run.
-- During the first team, play to K' vs Xiangfei. Prepare the strikers, spacing,
-- HP and stock. P2 remains controlled by the game.
-- No writes to points, hit state, timer, bonus or settlement.

assert(emu.romname()=='kof99','Use MAME kof99 only')
local m=manager.machine
local cpu=m.devices[':maincpu']
local s=cpu.spaces['program']
local function b(a) return s:read_u8(a) end
local function w(a) return s:read_u16(a) end
local function l(a) return s:read_u32(a) end
local function h(a) return s:read_i16(a) end
local function wb(a,v) s:write_u8(a,v) end
local function ww(a,v) s:write_u16(a,v) end
local function key(n,v)
 for _,field in pairs(m.ioport.ports[n].fields) do if field.enabled then field:set_value((v&field.mask)~=0 and 1 or 0) end end
end
local f=0
local function press(v) key(':edge:joy:JOY1',v) end
local function start()
 key(':AUDIO_COIN',f>=300 and f<305 and 1 or 0)
 key(':edge:joy:START',f>=360 and f<370 and 1 or 0)
 local v=f>=450 and f%60<9 and 16 or 0
 if f>=550 and f<=950 and f%60>=30 and f%60<35 then v=8 end
 return v
end

local o=assert(io.open('k99log.csv','w'))
local t=0
o:write('frame,t,hp1,hp2,base,output,rating,time,lifeBonus,timeBonus,perfect,sweep,p1state,p2state,p1,p2,st1,st2,flag,source,pending,key1,key2\n')
local dirs={['6']=8,['4']=4,['3']=10,['2']=2,['1']=6}
local function cmd(s,btn,finish,p2)
 local dt=t-finish
 if dt>5 or dt<4-#s*4 then return 0 end
 local i=math.min(#s,#s+dt//4)
 local a=dirs[s:sub(i,i)]
 if not p2 and a~=2 then a=a~12 end
 return dt>=0 and a|btn or a
end

fs=emu.add_machine_frame_notifier(function()
 f=f+1
 if f<=0 then return end
 t=f-7430
 local p1,p2=0,0
 if f<=6750 then
 local a=start()
 if f>=450 and f<925 then a=(f%60<9 and 16 or 0) end
 if f>=925 then a=(f%50<6 and (16<<(math.floor(f/50)%4)) or 0) end
 local x=h(0x108118);local y=h(0x108318);local dir=x<=y and 8 or 4
 local dist=math.abs(x-y);local hp=h(0x108438)
 if f>900 and hp>0 and h(0x108238)>0 and w(0x108370)<36 then
  local btn=64
  if dist>52 then a=dir
  elseif f%10<4 then a=btn
  else a=0 end
 end

  p1=a
 elseif f==6751 then
  -- P1 striker Kyo-1. CPU striker Kasumi. No writes to BA or the base score.
  wb(0x10a7fc,29);wb(0x10a810,22);wb(0x10a811,21)
 end
 -- Start the encounter on the right, facing left. Stock, HP and spacing only.
 if t==1 then

  ww(0x1081e8,0x9000);ww(0x1083e8,0x9000)
  ww(0x108238,101);ww(0x108438,22)
  s:write_u32(0x108118,520<<16);s:write_u32(0x108318,310<<16)
 end
 -- BC, then regular Chain Drive facing left. Repeat to end the glitched state.
 if t>=38 and t<43 then p1=96 end

 if t>=88 and t<=117 then p1=cmd('2363214',16,112,false) end

 if t>=346 and t<=375 then p1=cmd('2363214',16,370,false) end
 press(p1)

 if t>=-10 then
  o:write(string.format('%d,%d,%d,%d,%X,%X,%X,%X,%d,%d,%d,%d,%X,%X,%X,%X,%d,%d,%X,%X,%X,%d,%d\n',f,t,h(0x108238),h(0x108438),l(0x1081fc),w(0x10daa2),w(0x10ec78),b(0x10a7e6),w(0x10eb72),w(0x10eb70),w(0x10eb74),w(0x10ec74),l(0x108100),l(0x108300),w(0x108170),w(0x108370),b(0x1082e3),b(0x1084e3),b(0x10841d),l(0x1083b2),l(0x108404),p1,p2))
 end
 if t==258 or t==1400 or t==1500 then m.video:snapshot() end
 if t==1850 then print("BATTLE ABILITY",string.format("%04X",w(0x10ec78)));o:close();m:exit() end
end)
