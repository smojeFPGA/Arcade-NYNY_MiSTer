"""Writes the MRA files. usage: mkmra.py outdir"""
import sys, os
M = [('nyny01s.100','a2b76eca'),('nyny02s.099','ef2d4dae'),('nyny03s.098','2734c229'),('nyny04s.097','bd94087f'),('nyny05s.096','248b22c4'),('nyny06s.095','8c073052'),('nyny07s.094','d49d7429'),('nyny08.093','19ddb6c3'),('nyny09.092','a359c6f1'),('nyny10.091','a72a70fa'),('nyny11.snd','650450fc')]
A = [('ar-01','7b7e8f27'),('ar-02','81d9e172'),('ar-03','2c5feb05'),('ar-04','66fcbd7f'),('ar-05','b2320e20'),('ar-06','27b79cc0'),('ar-07','be77a477'),('ar-08','38569b25'),('nyny09.092','a359c6f1'),('nyny10.091','a72a70fa'),('ar-11','208f4488')]
G = [('gny%d.cpu'%i,c) for i,c in zip(range(1,11),'fb5b8f17 d248dd93 223a9d09 7964ec1f 4799dcfc 4839d4d2 b7564c5b e0bf7d00 639bc81a 73764021'.split())]+[('nyny11.snd','650450fc')]
DIP = '''    <switches default="83,C3,00">
        <dip name="UFO bombs (screens 3+)" bits="0,1" ids="6,3,12,9"/>
        <dip name="UFO bombs (screens 1-2)" bits="2" ids="9,6"/>
        <dip name="Voice volume" bits="7" ids="Low,High"/>
        <dip name="Coinage" bits="8,9" ids="Free Play,1C 2P,2C 1P,1C 1P"/>
        <dip name="Bonus game" bits="11,12" ids="10000,15000,5000,None"/>
        <dip name="Bonus life" bits="14" ids="3000,5000"/>
        <dip name="Bonus life awarded" bits="15" ids="No,Yes"/>
        <dip name="Flip screen" bits="16" ids="Off,On"/>
        <dip name="Cabinet" bits="17" ids="Upright,Cocktail"/>
        <dip name="V position" bits="18,20" ids="0,+1,+2,+3,0 (alt),-3,-2,-1"/>
        <dip name="H position" bits="21,23" ids="0,+3,+2,+1,0 (alt),-3,-2,-1"/>
    </switches>'''
def mra(title, sn, parent, year, man, zips, parts, sub=''):
    os.makedirs(os.path.join(sys.argv[1], sub), exist_ok=True)
    p = '\n'.join(f'        <part name="{n}" crc="{c}"/>' for n, c in parts)
    open(os.path.join(sys.argv[1], sub, title + '.mra'), 'w', newline='\n').write(f'''<misterromdescription>
    <name>{title}</name>
    <setname>{sn}</setname>
    <parent>{parent}</parent>
    <mameversion>0289</mameversion>
    <rbf>NYNY</rbf>
    <year>{year}</year>
    <manufacturer>{man}</manufacturer>
    <category>Shooter</category>
    <rotation>vertical (ccw)</rotation>
    <players>2 (alternating)</players>
    <joystick>2-way horizontal</joystick>
    <num_buttons>1</num_buttons>
    <buttons names="Fire,Coin,Start 1P,Start 2P,Pause,Service Coin,Test" default="A,Select,Start,R,L"/>
{DIP}
    <!-- main 6809 (14K), sound 6802 #1 (6K), sound 6802 #2 (2K) -->
    <rom index="0" zip="{zips}" md5="none">
{p}
    </rom>
    <rom index="4"></rom>
    <nvram index="4" size="256"/>
</misterromdescription>
''')
mra('New York! New York!','nyny','nyny',1980,'Sigma Enterprises Inc.','nyny.zip',M)
mra('Waga Seishun no Arcadia','warcadia','nyny',1982,'Sigma Enterprises Inc.','warcadia.zip|nyny.zip',A)
mra('New York! New York! (Gottlieb)','nynyg','nyny',1980,'Sigma Enterprises Inc. (Gottlieb license)','nynyg.zip|nyny.zip',G,'_alternatives/_New York! New York!')
