from pathlib import Path
from unicorn import Uc,UC_ARCH_M68K,UC_MODE_BIG_ENDIAN
from unicorn.m68k_const import *
import hashlib
buf=Path('prog.bin').read_bytes()
assert hashlib.sha256(buf).hexdigest()=='7ae1258b9f18dd7d9f60c1f7ba6dc4c530c099f61c46b3398d6ab39896c2b6b5'
def bcd(n):return int(str(n),16)
def calc(lv,n,old,p,h,t,f,s):
 u=Uc(UC_ARCH_M68K,UC_MODE_BIG_ENDIAN)
 u.ctl_set_cpu_model(UC_CPU_M68K_M68000)
 u.mem_map(0,0x200000);u.mem_write(0,buf)
 for reg,value in [(UC_M68K_REG_SR,0x2000),(UC_M68K_REG_A7,0x10ff00),(UC_M68K_REG_A5,0x108000)]:u.reg_write(reg,value)
 def w(a,v,z=2):u.mem_write(a,v.to_bytes(z,'big'))
 w(0x10a796,(1<<n)-1,4);w(0x1000cf,lv-1,1)
 for i,(addr,val) in enumerate([(0x10eb72,h),(0x10eb70,t),(0x10eb74,f),(0x10ec74,s),(0x10daa2,bcd(p)),(0x10ec78,bcd(old))]):
  w(0x10ec82+4*i,addr,4);w(addr,val)
 u.emu_start(0x9c726,0x9c7a6,count=10000)
 assert u.reg_read(UC_M68K_REG_PC)==0x9c7a6
 actual=int(u.mem_read(0x10daa2,2).hex())
 addr=int.from_bytes(buf[0x37258+4*(lv-1):0x37258+4*lv],'big')
 mult=buf[addr+n]+1
 assert actual==(p+mult*(h+t+f+s)+n*old)//(n+1)
 return actual
if __name__=='__main__':
 for lv in range(1,9):
  for n in range(5):calc(lv,n,213,127,30,14,10,0)
 print('40/40')
 for v in [(4,0,0,129,17,18,5,0),(8,0,0,107,29,18,10,5),(8,0,0,144,30,18,15,5),(8,0,0,271,30,11,15,5),(8,0,0,319,30,7,15,5)]:print(*v,'=>',calc(*v))
