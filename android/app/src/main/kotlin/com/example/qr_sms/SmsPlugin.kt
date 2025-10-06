package com.example.qr_sms

import android.Manifest
import android.app.Activity
import android.content.pm.PackageManager
import android.telephony.SmsManager
import android.telephony.SubscriptionInfo
import android.telephony.SubscriptionManager
import android.os.Build
import android.util.Log
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.embedding.engine.plugins.activity.ActivityAware
import io.flutter.embedding.engine.plugins.activity.ActivityPluginBinding
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.MethodChannel.MethodCallHandler
import io.flutter.plugin.common.MethodChannel.Result
import io.flutter.plugin.common.PluginRegistry

class SmsPlugin: FlutterPlugin, MethodCallHandler, ActivityAware, PluginRegistry.RequestPermissionsResultListener {
    private lateinit var channel: MethodChannel
    private var activity: Activity? = null
    private val SMS_PERMISSION_REQUEST_CODE = 1001
    private var pendingResult: Result? = null
    
    companion object {
        private const val TAG = "SmsPlugin"
    }

    override fun onAttachedToEngine(flutterPluginBinding: FlutterPlugin.FlutterPluginBinding) {
        channel = MethodChannel(flutterPluginBinding.binaryMessenger, "qr_sms/sms")
        channel.setMethodCallHandler(this)
    }

    override fun onMethodCall(call: MethodCall, result: Result) {
        Log.d(TAG, "Method called: ${call.method}")
        when (call.method) {
            "sendSMS" -> {
                val phoneNumber = call.argument<String>("phoneNumber")
                val message = call.argument<String>("message")
                val simSlot = call.argument<Int>("simSlot") ?: -1
                
                Log.d(TAG, "sendSMS called - Phone: $phoneNumber, SimSlot: $simSlot, MessageLength: ${message?.length}")
                
                if (phoneNumber == null || message == null) {
                    Log.e(TAG, "Invalid arguments: phoneNumber=$phoneNumber, message=$message")
                    result.error("INVALID_ARGUMENTS", "Phone number and message are required", null)
                    return
                }
                
                sendSMS(phoneNumber, message, simSlot, result)
            }
            "getAvailableSims" -> {
                Log.d(TAG, "getAvailableSims called")
                getAvailableSims(result)
            }
            "checkSMSPermission" -> {
                Log.d(TAG, "checkSMSPermission called")
                checkSMSPermission(result)
            }
            "requestSMSPermission" -> {
                Log.d(TAG, "requestSMSPermission called")
                requestSMSPermission(result)
            }
            "checkPhoneStatePermission" -> {
                Log.d(TAG, "checkPhoneStatePermission called")
                checkPhoneStatePermission(result)
            }
            "requestPhoneStatePermission" -> {
                Log.d(TAG, "requestPhoneStatePermission called")
                requestPhoneStatePermission(result)
            }
            else -> {
                Log.w(TAG, "Method not implemented: ${call.method}")
                result.notImplemented()
            }
        }
    }

    private fun sendSMS(phoneNumber: String, message: String, simSlot: Int, result: Result) {
        Log.d(TAG, "Starting SMS send process...")
        val activity = this.activity
        if (activity == null) {
            Log.e(TAG, "Activity not available")
            result.error("NO_ACTIVITY", "Activity not available", null)
            return
        }

        Log.d(TAG, "Checking SMS permission...")
        if (ContextCompat.checkSelfPermission(activity, Manifest.permission.SEND_SMS) != PackageManager.PERMISSION_GRANTED) {
            Log.e(TAG, "SMS permission not granted")
            result.error("NO_PERMISSION", "SMS permission not granted", null)
            return
        }

        try {
            Log.d(TAG, "Permission granted, preparing SMS manager...")
            val smsManager = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.LOLLIPOP_MR1 && simSlot >= 0) {
                Log.d(TAG, "Using specific SIM slot: $simSlot")
                // Use specific SIM slot for dual-SIM devices
                val subscriptionManager = SubscriptionManager.from(activity)
                val subscriptions = subscriptionManager.activeSubscriptionInfoList
                
                Log.d(TAG, "Available subscriptions: ${subscriptions?.size ?: 0}")
                if (subscriptions != null) {
                    val sortedSubscriptions = subscriptions.sortedBy { it.simSlotIndex }
                    for (i in sortedSubscriptions.indices) {
                        Log.d(TAG, "Subscription $i: ID=${sortedSubscriptions[i].subscriptionId}, Name=${sortedSubscriptions[i].displayName}, Carrier=${sortedSubscriptions[i].carrierName}, SlotIndex=${sortedSubscriptions[i].simSlotIndex}")
                    }
                }
                
                if (subscriptions != null && simSlot < subscriptions.size) {
                    val sortedSubscriptions = subscriptions.sortedBy { it.simSlotIndex }
                    val selectedSubscription = sortedSubscriptions[simSlot]
                    val subscriptionId = selectedSubscription.subscriptionId
                    Log.d(TAG, "Selected SIM subscription ID: $subscriptionId")
                    Log.d(TAG, "SIM details: ${selectedSubscription.displayName} - ${selectedSubscription.carrierName} (Physical Slot: ${selectedSubscription.simSlotIndex})")
                    SmsManager.getSmsManagerForSubscriptionId(subscriptionId)
                } else {
                    Log.w(TAG, "Invalid SIM slot ($simSlot) or no subscriptions available (${subscriptions?.size ?: 0}), using default")
                    SmsManager.getDefault()
                }
            } else {
                Log.d(TAG, "Using default SMS manager (Android < 5.1 or simSlot < 0)")
                SmsManager.getDefault()
            }
            
            Log.d(TAG, "Dividing message into parts...")
            val parts = smsManager.divideMessage(message)
            Log.d(TAG, "Message divided into ${parts.size} parts")
            
            Log.d(TAG, "Sending SMS to $phoneNumber...")
            if (parts.size == 1) {
                Log.d(TAG, "Sending single SMS message")
                smsManager.sendTextMessage(phoneNumber, null, message, null, null)
            } else {
                Log.d(TAG, "Sending multipart SMS message")
                smsManager.sendMultipartTextMessage(phoneNumber, null, parts, null, null)
            }
            
            Log.i(TAG, "SMS sent successfully to $phoneNumber using ${if (simSlot >= 0) "SIM slot $simSlot" else "default SIM"}")
            result.success("Message sent successfully")
        } catch (e: Exception) {
            Log.e(TAG, "Failed to send SMS", e)
            result.error("SMS_FAILED", "Failed to send SMS: ${e.message}", null)
        }
    }

    private fun getAvailableSims(result: Result) {
        Log.d(TAG, "Getting available SIMs...")
        val activity = this.activity
        if (activity == null) {
            Log.e(TAG, "Activity not available for SIM detection")
            result.error("NO_ACTIVITY", "Activity not available", null)
            return
        }

        try {
            val simsList = mutableListOf<Map<String, Any>>()
            
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.LOLLIPOP_MR1) {
                Log.d(TAG, "Android 5.1+, checking for multiple SIMs...")
                val subscriptionManager = SubscriptionManager.from(activity)
                
                // Check for READ_PHONE_STATE permission for SIM details
                val hasPhoneStatePermission = ContextCompat.checkSelfPermission(activity, Manifest.permission.READ_PHONE_STATE) == PackageManager.PERMISSION_GRANTED
                Log.d(TAG, "READ_PHONE_STATE permission: $hasPhoneStatePermission")
                
                val subscriptions = subscriptionManager.activeSubscriptionInfoList
                Log.d(TAG, "Total active subscriptions found: ${subscriptions?.size ?: 0}")
                
                if (subscriptions != null && subscriptions.isNotEmpty()) {
                    // Sort subscriptions by SIM slot index to ensure consistent ordering
                    val sortedSubscriptions = subscriptions.sortedBy { it.simSlotIndex }
                    Log.d(TAG, "Sorted subscriptions by slot index")
                    
                    for (i in sortedSubscriptions.indices) {
                        val subscription = sortedSubscriptions[i]
                        Log.d(TAG, "Processing SIM $i:")
                        Log.d(TAG, "  - Subscription ID: ${subscription.subscriptionId}")
                        Log.d(TAG, "  - Display Name: ${subscription.displayName}")
                        Log.d(TAG, "  - Carrier Name: ${subscription.carrierName}")
                        Log.d(TAG, "  - SIM Slot Index: ${subscription.simSlotIndex}")
                        Log.d(TAG, "  - Phone Number: ${if (hasPhoneStatePermission) subscription.number else "Permission Required"}")
                        
                        val simInfo = mapOf<String, Any>(
                            "slot" to i, // Use sequential index for app logic
                            "subscriptionId" to subscription.subscriptionId,
                            "displayName" to (subscription.displayName?.toString() ?: "SIM ${i + 1}"),
                            "carrierName" to (subscription.carrierName?.toString() ?: "Unknown Carrier"),
                            "phoneNumber" to if (hasPhoneStatePermission) (subscription.number ?: "Unknown") else "Permission Required",
                            "simSlotIndex" to subscription.simSlotIndex // Keep original slot index for reference
                        )
                        simsList.add(simInfo)
                    }
                } else {
                    Log.w(TAG, "No active subscriptions found")
                }
            } else {
                Log.d(TAG, "Android < 5.1, SIM detection not supported")
            }
            
            // If no SIMs found, add default SIM entries for dual-SIM devices
            if (simsList.isEmpty()) {
                Log.d(TAG, "No SIMs detected, adding default SIM entries for dual-SIM support")
                
                // Check if device might be dual-SIM by checking for multiple physical slots
                val telephonyManager = activity.getSystemService(android.content.Context.TELEPHONY_SERVICE) as android.telephony.TelephonyManager?
                val isMultiSim = telephonyManager?.phoneCount ?: 1 > 1
                
                Log.d(TAG, "Device phone count: ${telephonyManager?.phoneCount ?: 1}, isMultiSim: $isMultiSim")
                
                if (isMultiSim) {
                    // Add entries for both SIM slots
                    for (i in 0 until (telephonyManager?.phoneCount ?: 2)) {
                        val defaultSim = mapOf<String, Any>(
                            "slot" to i,
                            "subscriptionId" to -1,
                            "displayName" to "SIM ${i + 1}",
                            "carrierName" to "Unknown Carrier",
                            "phoneNumber" to "Permission Required",
                            "simSlotIndex" to i
                        )
                        simsList.add(defaultSim)
                    }
                } else {
                    // Single SIM device
                    val defaultSim = mapOf<String, Any>(
                        "slot" to 0,
                        "subscriptionId" to -1,
                        "displayName" to "Default SIM",
                        "carrierName" to "Unknown Carrier",
                        "phoneNumber" to "Permission Required",
                        "simSlotIndex" to 0
                    )
                    simsList.add(defaultSim)
                }
            }
            
            Log.i(TAG, "Returning ${simsList.size} SIM(s)")
            simsList.forEachIndexed { index, sim ->
                Log.i(TAG, "SIM $index: ${sim["displayName"]} - ${sim["carrierName"]} (Slot: ${sim["simSlotIndex"]})")
            }
            
            result.success(simsList)
        } catch (e: Exception) {
            Log.e(TAG, "Failed to get SIM information", e)
            result.error("SIM_ERROR", "Failed to get SIM information: ${e.message}", null)
        }
    }

    private fun checkSMSPermission(result: Result) {
        val activity = this.activity
        if (activity == null) {
            result.error("NO_ACTIVITY", "Activity not available", null)
            return
        }

        val hasPermission = ContextCompat.checkSelfPermission(activity, Manifest.permission.SEND_SMS) == PackageManager.PERMISSION_GRANTED
        result.success(hasPermission)
    }

    private fun requestSMSPermission(result: Result) {
        val activity = this.activity
        if (activity == null) {
            result.error("NO_ACTIVITY", "Activity not available", null)
            return
        }

        if (ContextCompat.checkSelfPermission(activity, Manifest.permission.SEND_SMS) == PackageManager.PERMISSION_GRANTED) {
            result.success(true)
            return
        }

        pendingResult = result
        ActivityCompat.requestPermissions(activity, arrayOf(Manifest.permission.SEND_SMS), SMS_PERMISSION_REQUEST_CODE)
    }

    private fun checkPhoneStatePermission(result: Result) {
        val activity = this.activity
        if (activity == null) {
            result.error("NO_ACTIVITY", "Activity not available", null)
            return
        }

        val hasPermission = ContextCompat.checkSelfPermission(activity, Manifest.permission.READ_PHONE_STATE) == PackageManager.PERMISSION_GRANTED
        result.success(hasPermission)
    }

    private fun requestPhoneStatePermission(result: Result) {
        val activity = this.activity
        if (activity == null) {
            result.error("NO_ACTIVITY", "Activity not available", null)
            return
        }

        if (ContextCompat.checkSelfPermission(activity, Manifest.permission.READ_PHONE_STATE) == PackageManager.PERMISSION_GRANTED) {
            result.success(true)
            return
        }

        pendingResult = result
        ActivityCompat.requestPermissions(activity, arrayOf(Manifest.permission.READ_PHONE_STATE), SMS_PERMISSION_REQUEST_CODE)
    }

    override fun onRequestPermissionsResult(requestCode: Int, permissions: Array<out String>, grantResults: IntArray): Boolean {
        if (requestCode == SMS_PERMISSION_REQUEST_CODE) {
            val granted = grantResults.isNotEmpty() && grantResults[0] == PackageManager.PERMISSION_GRANTED
            pendingResult?.success(granted)
            pendingResult = null
            return true
        }
        return false
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        channel.setMethodCallHandler(null)
    }

    override fun onAttachedToActivity(binding: ActivityPluginBinding) {
        activity = binding.activity
        binding.addRequestPermissionsResultListener(this)
    }

    override fun onDetachedFromActivityForConfigChanges() {
        activity = null
    }

    override fun onReattachedToActivityForConfigChanges(binding: ActivityPluginBinding) {
        activity = binding.activity
        binding.addRequestPermissionsResultListener(this)
    }

    override fun onDetachedFromActivity() {
        activity = null
    }
}