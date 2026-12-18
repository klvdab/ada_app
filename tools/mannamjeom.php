<?php
/* 만남점 확인 창구 1.0.0 (261218-47, 대클, 이사장님 승인 12-18 18시 30분) — 점지도 앱이 POST(JSON)로 부름.
   a=mok 확인할 곳(가까운 차례), a=olligi 걸어서 확인한 것 하나. 자리는 걸음과 보폭으로만 정함. 서로 다른 두 분이 2.5미터 안으로 맞으면 확인됨.
   같은 분이 거듭 하시는 것은 막지 않음 — 가장 새것 세 번의 가운데 값을 그분의 값으로(이사장님 12-18 18시 53분). 밀려난 것은 jeon 에 남김 */
error_reporting(0); date_default_timezone_set('Asia/Seoul');
$D = getenv('MJ_JARI') ?: '/srv/lvd/data500/jeom_gallae'; $B = getenv('MJ_B') ?: 'http://127.0.0.1:8095';
function dap($o) { header('Content-Type: application/json; charset=utf-8'); header('Cache-Control: no-store'); echo json_encode($o, JSON_UNESCAPED_UNICODE); exit; }
function mot($m) { dap(['ok' => false, 'msg' => $m]); }
if (($_GET['a'] ?? '') === 'sal') dap(['ok' => true, 'pan' => '1.0.0']);
$j = json_decode((string)file_get_contents('php://input', false, null, 0, 20000), true);
if ($_SERVER['REQUEST_METHOD'] !== 'POST' || !is_array($j)) mot('받은 것이 없습니다.');
$bh = $j['beonho'] ?? ''; $jam = $j['jam'] ?? '';
if (!is_string($bh) || !is_string($jam) || $bh === '' || $jam === '' || strlen($bh) > 40 || strlen($jam) > 80) mot('먼저 길눈 점지도에 등록해 주십시오.');
/* 봉사자인지는 보완 부탁 창구와 같은 방법으로 확인 */
$q = curl_init("$B/jeom/bowan.php?a=nae"); curl_setopt_array($q, [CURLOPT_POST => true, CURLOPT_RETURNTRANSFER => true, CURLOPT_TIMEOUT => 8, CURLOPT_HTTPHEADER => ['Content-Type: application/json'], CURLOPT_POSTFIELDS => json_encode(['beonho' => $bh, 'jam' => $jam])]);
$r = json_decode((string)curl_exec($q), true);
if (!is_array($r)) mot('협회 서버가 바쁩니다. 잠시 뒤 다시 해 주십시오.');
if (empty($r['ok'])) mot(is_string($r['msg'] ?? null) ? $r['msg'] : '등록을 확인하지 못했습니다.');
$M = json_decode((string)@file_get_contents("$D/mannamjeom.json"), true)['mok'] ?? [];
$lk = fopen("$D/hwagin.json", 'c+'); if (!$lk || !flock($lk, LOCK_EX)) mot('협회 서버가 바쁩니다.');
$H = json_decode((string)stream_get_contents($lk), true) ?: [];
if (($_GET['a'] ?? '') === 'mok') {
  $la = filter_var($j['lat'] ?? null, FILTER_VALIDATE_FLOAT); $lo = filter_var($j['lon'] ?? null, FILTER_VALIDATE_FLOAT); $o = [];
  foreach ($M as $k => $m) { $h = $H[$k] ?? []; if (!empty($h['doem'])) continue; $m['nae'] = count(array_filter($h['gi'] ?? [], fn($x) => $x['beonho'] === $bh));
    unset($m['sok']); $m['su'] = count(array_unique(array_column(array_filter($h['gi'] ?? [], fn($x) => $x['gwaen']), 'beonho'))); $m['m'] = $la !== false && $lo !== false && $la !== null && $lo !== null ? round(hypot(($m['lat'] - $la) * 110950, ($m['lon'] - $lo) * 111320 * cos(deg2rad($la)))) : null; $o[] = $m; }
  usort($o, fn($x, $y) => [$x['m'] ?? 0, -$x['su']] <=> [$y['m'] ?? 0, -$y['su']]); dap(['ok' => true, 'mok' => array_slice($o, 0, 50)]);
}
if (($_GET['a'] ?? '') !== 'olligi') mot('모르는 요청입니다.');
$k = is_string($j['id'] ?? null) ? $j['id'] : ''; if (!isset($M[$k])) mot('그 만남점은 이제 확인하지 않으셔도 됩니다. 점지도가 바뀌었습니다.');
$m = $M[$k]; $s = $m['sok']; $g1 = (int)($j['g1'] ?? 0); $g2 = (int)($j['g2'] ?? 0); $bo = (float)($j['bopok'] ?? 0); $dol = (float)($j['dol'] ?? 0); $geon = !empty($j['geonneom']);
if ($g1 < 4 || $g2 < 5 || $g1 > 1000 || $g2 > 1000 || $bo < 0.3 || $bo > 1.1) mot('걸음이나 보폭이 맞지 않습니다. 보폭을 다시 재신 뒤 해 주십시오.');
$h = $H[$k] ?? ['gi' => []]; if (!empty($h['doem'])) dap(['ok' => true, 'mal' => '고맙습니다. 이 만남점은 벌써 두 분이 확인해 주셨습니다.', 'doem' => true]);
$gaun = function ($v) { sort($v); $n = count($v); return $n % 2 ? $v[intdiv($n, 2)] : ($v[$n / 2 - 1] + $v[$n / 2]) / 2; };
$a = $g1 * $bo; $b = $g2 * $bo; $c = fmod($dol - ($m['si'] % 12) * 30 + 1260, 360) - 180;
$gwaen = abs($a - $m['geori']) <= max(15, $m['geori'] * 0.3) && abs($b - $m['geori2']) <= max(15, $m['geori2'] * 0.3) && abs($c) <= 50 && (!$geon || $s['geon']);
$h['gi'][] = ['beonho' => $bh, 'ttae' => date('Y-m-d H:i:s'), 'a' => round($a, 2), 'b' => round($b, 2), 'g1' => $g1, 'g2' => $g2, 'bopok' => $bo, 'dol' => $dol, 'geonneom' => $geon, 'gwaen' => $gwaen, 'pon' => substr((string)($j['pon'] ?? ''), 0, 20), 'pan' => substr((string)($j['pan'] ?? ''), 0, 12)];
$nae = array_keys(array_filter($h['gi'], fn($x) => $x['beonho'] === $bh));
while (count($nae) > 3) { $i = array_shift($nae); $h['jeon'][] = $h['gi'][$i]; unset($h['gi'][$i]); } $h['gi'] = array_values($h['gi']); $h['jeon'] = array_slice($h['jeon'] ?? [], -50); $beon = count($nae);
$bun = []; foreach ($h['gi'] as $x) if ($x['gwaen']) { $bun[$x['beonho']]['a'][] = $x['a']; $bun[$x['beonho']]['b'][] = $x['b']; }   // 한 분의 값은 세 번까지의 가운데 값
$bun = array_map(fn($x) => [$gaun($x['a']), $gaun($x['b'])], $bun); $doem = false;
if (isset($bun[$bh])) foreach ($bun as $q => $x) if ((string)$q !== $bh && abs($x[0] - $bun[$bh][0]) <= 2.5 && abs($x[1] - $bun[$bh][1]) <= 2.5) {
  $A = ($x[0] + $bun[$bh][0]) / 2; $BB = ($x[1] + $bun[$bh][1]) / 2; $doem = true;
  $h['doem'] = ['ttae' => date('Y-m-d H:i:s'), 'a' => $s['a'], 'ast' => (int)round($s['as'] + $s['an'] * $A / $s['ga']), 'b' => $s['b'], 'bst' => (int)round($s['bs'] - $s['bn'] * $BB / $s['gb']), 'si' => $m['si'], 'sok' => $s]; break; }
$h['got'] = ['gilA' => $m['gilA'], 'gilB' => $m['gilB'], 'si' => $m['si']]; $H[$k] = $h; $t = json_encode($H, JSON_UNESCAPED_UNICODE);
rewind($lk); if (!$t || fwrite($lk, $t) !== strlen($t)) mot('담지 못했습니다. 다시 눌러 주십시오.'); ftruncate($lk, strlen($t)); fflush($lk);
if ($doem) $mal = '고맙습니다. 두 분의 걸음이 맞아 확인된 만남점이 되었습니다.';
elseif ($geon && !$s['geon']) $mal = '고맙습니다. 찻길을 건너는 자리인데 점지도에 건널목 표시가 없어 아직 인정하지 못합니다. 건널목 표시가 있는 점지도가 필요합니다.';
elseif (!$gwaen) $mal = '고맙습니다. 걸음이나 방향이 점지도와 많이 달라 협회가 살펴보겠습니다.';
elseif (count($bun) > 1) $mal = '고맙습니다. 먼저 하신 분과 자리가 조금 달라 한 분이 더 확인해 주셔야 합니다.';
else $mal = ($beon > 1 ? "고맙습니다. {$beon}번 걸으신 것을 함께 셈해 더 정확해졌습니다. " : '고맙습니다. ') . '다른 한 분이 더 확인하시면 확인된 만남점이 됩니다.';
dap(['ok' => true, 'mal' => $mal, 'doem' => $doem]);
