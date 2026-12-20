package com.nova.focus

import android.app.Activity
import android.os.Bundle
import android.os.CountDownTimer
import android.graphics.Color
import android.graphics.Typeface
import android.graphics.drawable.GradientDrawable
import android.view.Gravity
import android.view.View
import android.widget.*
import android.content.res.ColorStateList

class MainActivity : Activity() {
    private val bg = Color.rgb(11, 11, 22)
    private val panel = Color.rgb(25, 24, 43)
    private val violet = Color.rgb(139, 92, 246)
    private val pale = Color.rgb(189, 168, 255)
    private val muted = Color.rgb(160, 157, 188)
    private lateinit var root: LinearLayout
    private var done = 0
    private var timer: CountDownTimer? = null
    private var seconds = 25 * 60
    private lateinit var timerLabel: TextView
    private lateinit var progressLabel: TextView

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        window.statusBarColor = bg
        window.navigationBarColor = bg
        window.decorView.systemUiVisibility = View.SYSTEM_UI_FLAG_LOW_PROFILE
        root = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            setPadding(dp(22), dp(20), dp(22), dp(18))
            setBackgroundColor(bg)
        }
        val scroll = ScrollView(this)
        scroll.addView(root)
        setContentView(scroll)
        buildHome()
    }

    private fun buildHome() {
        root.removeAllViews()
        text(root, "N O V A", 21, Color.WHITE, true, 0, 4)
        text(root, "SATURDAY  •  YOUR PERSONAL SPACE", 10, muted, true, 0, 18)
        text(root, "Your day, in orbit.", 29, Color.WHITE, true, 0, 5)
        text(root, "Small steps. Big momentum. ✦", 14, muted, false, 0, 18)

        val momentum = card(root, 146)
        text(momentum, "DAILY MOMENTUM", 10, pale, true, 0, 8)
        progressLabel = text(momentum, "$done / 3 completed", 25, Color.WHITE, true, 0, 7)
        val bar = ProgressBar(this, null, android.R.attr.progressBarStyleHorizontal).apply {
            max = 3; progress = done
            progressTintList = ColorStateList.valueOf(violet)
            progressBackgroundTintList = ColorStateList.valueOf(Color.rgb(54, 49, 75))
        }
        momentum.addView(bar, LinearLayout.LayoutParams(-1, dp(8)))
        text(momentum, "Keep your rhythm going ✨", 12, muted, false, 0, 4)

        text(root, "Today's focus", 20, Color.WHITE, true, 0, 4)
        text(root, "A little progress is still progress.", 12, muted, false, 0, 10)
        taskCard("Plan the week", "10 min  •  Personal", bar)
        taskCard("Study something new", "25 min  •  Learning", bar)
        taskCard("Take a mindful break", "5 min  •  Wellness", bar)

        val focus = card(root, 112)
        text(focus, "◉  FOCUS MODE", 11, pale, true, 0, 8)
        text(focus, "Make room for deep work.", 17, Color.WHITE, true, 0, 5)
        text(focus, "A calm 25-minute session, just for you.", 12, muted, false, 0, 10)
        button(focus, "Enter focus mode  →") { showFocus() }

        text(root, "NOVA  •  FIND YOUR FLOW", 10, muted, true, 0, 14)
    }

    private fun taskCard(title: String, subtitle: String, bar: ProgressBar) {
        val box = card(root, 74)
        val row = LinearLayout(this).apply { orientation = LinearLayout.HORIZONTAL; gravity = Gravity.CENTER_VERTICAL }
        val check = CheckBox(this).apply {
            buttonTintList = ColorStateList.valueOf(pale)
            setOnCheckedChangeListener { _, checked ->
                done = (done + if (checked) 1 else -1).coerceIn(0, 3)
                progressLabel.text = "$done / 3 completed"
                bar.progress = done
            }
        }
        row.addView(check, LinearLayout.LayoutParams(dp(42), dp(48)))
        val texts = LinearLayout(this).apply { orientation = LinearLayout.VERTICAL; gravity = Gravity.CENTER_VERTICAL }
        text(texts, title, 14, Color.WHITE, true, 0, 3)
        text(texts, subtitle, 11, muted, false, 0, 0)
        row.addView(texts, LinearLayout.LayoutParams(0, -2, 1f))
        box.addView(row)
    }

    private fun showFocus() {
        root.removeAllViews()
        text(root, "N O V A   /   F O C U S", 13, pale, true, 0, 22)
        text(root, "One thing at a time.", 28, Color.WHITE, true, 0, 8)
        text(root, "Your space to do meaningful work.", 13, muted, false, 0, 34)
        val timerCard = card(root, 260)
        timerLabel = text(timerCard, "25:00", 52, Color.WHITE, true, 0, 10)
        timerLabel.gravity = Gravity.CENTER
        text(timerCard, "DEEP WORK SESSION", 11, pale, true, 0, 12).gravity = Gravity.CENTER
        text(timerCard, "Breathe in. Begin. ✦", 16, muted, false, 0, 18).gravity = Gravity.CENTER
        button(root, "Start session") { startTimer() }
        button(root, "Pause / Reset") {
            timer?.cancel(); timer = null; seconds = 25 * 60
            timerLabel.text = "25:00"
        }
        button(root, "← Back to dashboard") { timer?.cancel(); buildHome() }
    }

    private fun startTimer() {
        timer?.cancel()
        timer = object : CountDownTimer(seconds * 1000L, 1000L) {
            override fun onTick(millis: Long) {
                seconds = (millis / 1000L).toInt()
                timerLabel.text = String.format("%02d:%02d", seconds / 60, seconds % 60)
            }
            override fun onFinish() {
                seconds = 0; timerLabel.text = "00:00"
                Toast.makeText(this@MainActivity, "Session complete. Great focus! ✦", Toast.LENGTH_LONG).show()
            }
        }.start()
    }

    private fun card(parent: LinearLayout, height: Int): LinearLayout {
        val c = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            setPadding(dp(17), dp(14), dp(17), dp(12))
            background = shape(panel, 22)
        }
        parent.addView(c, LinearLayout.LayoutParams(-1, dp(height)).apply { bottomMargin = dp(12) })
        return c
    }

    private fun text(parent: LinearLayout, value: String, size: Int, color: Int, bold: Boolean, top: Int, bottom: Int): TextView {
        val t = TextView(this).apply {
            text = value; textSize = size.toFloat(); setTextColor(color)
            typeface = if (bold) Typeface.create("sans-serif-medium", Typeface.BOLD) else Typeface.create("sans-serif", Typeface.NORMAL)
            setPadding(0, dp(top), 0, dp(bottom))
        }
        parent.addView(t, LinearLayout.LayoutParams(-1, -2))
        return t
    }

    private fun button(parent: LinearLayout, label: String, action: () -> Unit) {
        val b = TextView(this).apply {
            text = label; textSize = 14f; typeface = Typeface.DEFAULT_BOLD
            setTextColor(Color.WHITE); gravity = Gravity.CENTER
            background = shape(violet, 18); setPadding(dp(12), dp(17), dp(12), dp(17))
            setOnClickListener { action() }
        }
        parent.addView(b, LinearLayout.LayoutParams(-1, -2).apply { bottomMargin = dp(10) })
    }

    private fun shape(color: Int, radius: Int) = GradientDrawable().apply {
        setColor(color); cornerRadius = dp(radius).toFloat()
    }
    private fun dp(value: Int) = (value * resources.displayMetrics.density).toInt()
}
