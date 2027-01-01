# 진짜 윈도에서 공유 폴더 둘을 만들어 옮기기 부분을 시험(지어낸 이름만 씀)
[Console]::OutputEncoding=[Text.Encoding]::UTF8; "판 $($PSVersionTable.PSVersion)"
Add-Type -TypeDefinition ([IO.File]::ReadAllText("$PWD\sihum\win\omgim2.cs",[Text.Encoding]::UTF8))
python sihum\win\junbi.py
New-SmbShare -Name 'gaA' -Path 'C:\s\gaA' -FullAccess Everyone | Out-Null; New-SmbShare -Name 'naB' -Path 'C:\s\naB' -FullAccess Everyone | Out-Null
$gin='Gin - Ireum e Albeom - Nicolò Test, Orchestre de l''Opéra (2025.Château de Test Spectacles) Aaaaaaaaaaaaaaaaaaaa'
foreach($r in 1,2){ "--- $r 번째"
 foreach($j in @(@('시험 #1 [FLAC]','gaA','음악/05 재즈'),@($gin,'gaA','음악/03 가/성악과 오페라'),@('이미 있는 것','gaA','음악/05 재즈'),@('[재공] 글.txt','naB','올리기'),@('모음 (181개)','naB','올리기'),@('없는 것','gaA','음악/05 재즈'))){ "$($j[0]) => " + [Omgim2]::Il('\\127.0.0.1','gaA','올리기',$j[1],$j[2].Split('/'),$j[0],'_보관\올리기') } }
python -c "import os; [print(os.path.join(a,f)[7:]) for a,b,c in os.walk('\\\\?\\C:\\s') for f in c]"
