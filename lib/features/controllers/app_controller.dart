import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/utils/validators.dart';
import '../../core/services/native_sms_service.dart';
import '../contacts/models/contact.dart';

/// Application state model that holds the current state of the app
class AppState {
  /// The message text extracted from QR code or manually entered
  final String messageText;
  
  /// List of recipient phone numbers
  final List<String> recipients;
  
  /// Currently selected SIM card for sending SMS
  final SimInfo? selectedSim;
  
  /// Whether the app is currently processing something
  final bool isLoading;
  
  /// Current error message, if any
  final String? errorMessage;
  
  /// Whether the message is editable in preview screen
  final bool isMessageEditable;

  const AppState({
    this.messageText = '',
    this.recipients = const [],
    this.selectedSim,
    this.isLoading = false,
    this.errorMessage,
    this.isMessageEditable = false,
  });

  /// Creates a copy of this state with some fields replaced with new values
  AppState copyWith({
    String? messageText,
    List<String>? recipients,
    SimInfo? selectedSim,
    bool? isLoading,
    String? errorMessage,
    bool? isMessageEditable,
    bool clearError = false,
    bool clearSim = false,
  }) {
    return AppState(
      messageText: messageText ?? this.messageText,
      recipients: recipients ?? this.recipients,
      selectedSim: clearSim ? null : (selectedSim ?? this.selectedSim),
      isLoading: isLoading ?? this.isLoading,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      isMessageEditable: isMessageEditable ?? this.isMessageEditable,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is AppState &&
        other.messageText == messageText &&
        other.recipients.length == recipients.length &&
        other.isLoading == isLoading &&
        other.errorMessage == errorMessage &&
        other.isMessageEditable == isMessageEditable;
  }

  @override
  int get hashCode {
    return messageText.hashCode ^
        recipients.hashCode ^
        isLoading.hashCode ^
        errorMessage.hashCode ^
        isMessageEditable.hashCode;
  }
}

/// Main application controller that manages the app state
class AppController extends StateNotifier<AppState> {
  AppController() : super(const AppState());

  /// Sets the message text (typically from QR scan)
  void setMessage(String text) {
    final validation = Validators.validateQRContent(text);
    if (validation != null) {
      state = state.copyWith(errorMessage: validation);
      return;
    }
    
    state = state.copyWith(
      messageText: text,
      clearError: true,
    );
  }

  /// Updates the message text (for editing in preview)
  void updateMessage(String text) {
    state = state.copyWith(messageText: text);
  }

  /// Toggles message edit mode
  void toggleMessageEdit() {
    state = state.copyWith(isMessageEditable: !state.isMessageEditable);
  }

  /// Updates the selected SIM card
  void updateSelectedSim(SimInfo? sim) {
    state = state.copyWith(selectedSim: sim);
  }

  /// Clears the selected SIM card
  void clearSelectedSim() {
    state = state.copyWith(clearSim: true);
  }

  /// Adds recipients from manual input (comma-separated)
  void addRecipientsFromText(String input) {
    final newNumbers = Validators.parsePhoneNumbers(input);
    final allRecipients = [...state.recipients, ...newNumbers];
    final uniqueRecipients = Validators.removeDuplicateNumbers(allRecipients);
    
    final validation = Validators.validateRecipients(uniqueRecipients);
    if (validation != null) {
      state = state.copyWith(errorMessage: validation);
      return;
    }
    
    state = state.copyWith(
      recipients: uniqueRecipients,
      clearError: true,
    );
  }

  /// Adds a single recipient
  void addRecipient(String phoneNumber) {
    if (!Validators.isValidPhoneNumber(phoneNumber)) {
      state = state.copyWith(errorMessage: 'Invalid phone number format');
      return;
    }
    
    final formattedNumber = Validators.formatPhoneNumber(phoneNumber);
    if (state.recipients.contains(formattedNumber)) {
      state = state.copyWith(errorMessage: 'Recipient already added');
      return;
    }
    
    final newRecipients = [...state.recipients, formattedNumber];
    final validation = Validators.validateRecipients(newRecipients);
    if (validation != null) {
      state = state.copyWith(errorMessage: validation);
      return;
    }
    
    state = state.copyWith(
      recipients: newRecipients,
      clearError: true,
    );
  }

  /// Removes a recipient
  void removeRecipient(String phoneNumber) {
    final newRecipients = state.recipients.where((r) => r != phoneNumber).toList();
    state = state.copyWith(recipients: newRecipients, clearError: true);
  }

  /// Clears all recipients
  void clearRecipients() {
    state = state.copyWith(recipients: [], clearError: true);
  }

  /// Sets recipients from contact list
  void setRecipientsFromContacts(List<Contact> contacts) {
    final phoneNumbers = contacts.map((contact) => contact.phoneNumber).toList();
    final validNumbers = phoneNumbers.where(Validators.isValidPhoneNumber).toList();
    final formattedNumbers = validNumbers.map(Validators.formatPhoneNumber).toList();
    final uniqueNumbers = Validators.removeDuplicateNumbers(formattedNumbers);
    
    final validation = Validators.validateRecipients(uniqueNumbers);
    if (validation != null) {
      state = state.copyWith(errorMessage: validation);
      return;
    }
    
    state = state.copyWith(
      recipients: uniqueNumbers,
      clearError: true,
    );
  }

  /// Sets loading state
  void setLoading(bool loading) {
    state = state.copyWith(isLoading: loading);
  }

  /// Clears error message
  void clearError() {
    state = state.copyWith(clearError: true);
  }

  /// Sends message via SMS to all recipients
  Future<bool> sendViaSMS() async {
    if (state.messageText.isEmpty) {
      state = state.copyWith(errorMessage: 'Message cannot be empty');
      return false;
    }
    
    if (state.recipients.isEmpty) {
      state = state.copyWith(errorMessage: 'No recipients selected');
      return false;
    }

    state = state.copyWith(isLoading: true, clearError: true);
    
    try {
      int successCount = 0;
      
      for (final recipient in state.recipients) {
        final smsUri = Uri(
          scheme: 'sms',
          path: recipient,
          queryParameters: {
            'body': state.messageText,
          },
        );
        
        final canLaunch = await canLaunchUrl(smsUri);
        if (canLaunch) {
          await launchUrl(smsUri);
          successCount++;
          // Small delay between launches to prevent overwhelming the system
          await Future.delayed(const Duration(milliseconds: 500));
        }
      }
      
      state = state.copyWith(isLoading: false);
      
      if (successCount == 0) {
        state = state.copyWith(errorMessage: 'Failed to send SMS messages');
        return false;
      }
      
      return true;
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Error sending SMS: ${e.toString()}',
      );
      return false;
    }
  }

  /// Sends message via WhatsApp to all recipients
  Future<bool> sendViaWhatsApp() async {
    if (state.messageText.isEmpty) {
      state = state.copyWith(errorMessage: 'Message cannot be empty');
      return false;
    }
    
    if (state.recipients.isEmpty) {
      state = state.copyWith(errorMessage: 'No recipients selected');
      return false;
    }

    state = state.copyWith(isLoading: true, clearError: true);
    
    try {
      int successCount = 0;
      
      for (final recipient in state.recipients) {
        final whatsappUri = Uri(
          scheme: 'https',
          host: 'wa.me',
          path: '/$recipient',
          queryParameters: {
            'text': state.messageText,
          },
        );
        
        final canLaunch = await canLaunchUrl(whatsappUri);
        if (canLaunch) {
          await launchUrl(whatsappUri, mode: LaunchMode.externalApplication);
          successCount++;
          // Delay between launches
          await Future.delayed(const Duration(milliseconds: 1000));
        }
      }
      
      state = state.copyWith(isLoading: false);
      
      if (successCount == 0) {
        state = state.copyWith(errorMessage: 'Failed to send WhatsApp messages');
        return false;
      }
      
      return true;
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Error sending WhatsApp messages: ${e.toString()}',
      );
      return false;
    }
  }

  /// Resets the entire app state
  void reset() {
    state = const AppState();
  }
}

/// Provider for the app controller
final appControllerProvider = StateNotifierProvider<AppController, AppState>((ref) {
  return AppController();
});