package com.example.chaqqon

import android.os.Bundle
import io.flutter.embedding.android.FlutterActivity

class MainActivity : FlutterActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        // 3D sahna 60 kadrga mo'ljallangan. 120 Hz ekranda kadrlar goh 8, goh 25 ms
        // turib, harakat titraydi: 60 Hz da har kadr bir xil turadi.
        window.attributes = window.attributes.apply { preferredRefreshRate = 60f }
    }
}
