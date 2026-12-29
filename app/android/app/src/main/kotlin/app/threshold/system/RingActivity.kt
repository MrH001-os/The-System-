package app.threshold.system

import android.app.Activity
import android.content.Intent
import android.graphics.Color
import android.os.Build
import android.os.Bundle
import android.view.Gravity
import android.view.WindowManager
import android.widget.Button
import android.widget.LinearLayout
import android.widget.TextView

/** The full-screen alarm. Native, so it opens at once and before unlocking. */
class RingActivity : Activity() {
    private lateinit var titles: TextView

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O_MR1) {
            setShowWhenLocked(true)
            setTurnScreenOn(true)
        } else {
            @Suppress("DEPRECATION")
            window.addFlags(
                WindowManager.LayoutParams.FLAG_SHOW_WHEN_LOCKED or
                    WindowManager.LayoutParams.FLAG_TURN_SCREEN_ON,
            )
        }
        window.addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
        setContentView(content())
        RingService.onTitlesChanged = ::update
        update()
    }

    override fun onDestroy() {
        super.onDestroy()
        RingService.onTitlesChanged = null
    }

    private fun update() {
        titles.text = RingService.titles
        if (RingService.titles.isEmpty()) finish()
    }

    private fun content() = LinearLayout(this).apply {
        val space = (24 * resources.displayMetrics.density).toInt()
        orientation = LinearLayout.VERTICAL
        gravity = Gravity.CENTER
        setPadding(space, space, space, space)
        setBackgroundColor(Color.rgb(8, 14, 26))
        titles = TextView(context).apply {
            textSize = 32f
            gravity = Gravity.CENTER
            setTextColor(Color.WHITE)
            setPadding(0, 0, 0, space * 2)
        }
        addView(titles)
        addView(answerButton("Stop", RingService.STOP, space))
        addView(answerButton("Snooze", RingService.SNOOZE, space))
    }

    private fun answerButton(label: String, action: String, space: Int) =
        Button(this).apply {
            text = label
            textSize = 22f
            minHeight = space * 4
            layoutParams = LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT,
                LinearLayout.LayoutParams.WRAP_CONTENT,
            ).apply { bottomMargin = space }
            setOnClickListener {
                startService(Intent(context, RingService::class.java).setAction(action))
            }
        }
}
