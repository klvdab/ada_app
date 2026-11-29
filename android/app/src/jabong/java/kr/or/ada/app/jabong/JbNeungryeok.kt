// 안드로이드 자봉 2.43.0 (261129-A40, 이사장님 지시 2026-11-29 「밖으로 표시나지 않게 내부적으로 표시를 두어 보완」) — 폰 기능 조용히 살피기
// 폰마다 되는 기능이 달라 어떤 분은 되고 어떤 분은 안 된다고 실망하지 않게, 화면에는 아무것도 말하지 않고
// 그린 길과 함께 이 폰이 무엇을 할 수 있는지만 남겨 협회가 보완할 때 씁니다(아이폰 JabongNeungryeok 과 같음).
//   ar 카메라 거리(구글 AR), malGigiAn 폰 안 받아쓰기, malSseul 받아쓰기, georeum 걸음 센서, hoejeon 회전 센서, gieap 기압(층 오르내림), nachimban 나침반
package kr.or.ada.app.jabong

import android.content.Context
import android.hardware.Sensor
import android.hardware.SensorManager
import android.os.Build
import android.speech.SpeechRecognizer
import org.json.JSONObject

object JbNeungryeok {
    fun salpigi(c: Context): JSONObject {
        val o = JSONObject()
        try {
            val sm = c.getSystemService(Context.SENSOR_SERVICE) as? SensorManager
            fun itna(t: Int) = sm?.getDefaultSensor(t) != null
            o.put("ar", JbKameraGeori.doenda(c))
            o.put("malGigiAn", Build.VERSION.SDK_INT >= 31 && try { SpeechRecognizer.isOnDeviceRecognitionAvailable(c) } catch (e: Exception) { false })
            o.put("malSseul", try { SpeechRecognizer.isRecognitionAvailable(c) } catch (e: Exception) { false })
            o.put("georeum", itna(Sensor.TYPE_STEP_COUNTER) || itna(Sensor.TYPE_STEP_DETECTOR))
            o.put("hoejeon", itna(Sensor.TYPE_GYROSCOPE))
            o.put("gieap", itna(Sensor.TYPE_PRESSURE))
            o.put("nachimban", itna(Sensor.TYPE_MAGNETIC_FIELD))
            o.put("os", "android " + Build.VERSION.SDK_INT)
        } catch (e: Exception) {}
        return o
    }
}
