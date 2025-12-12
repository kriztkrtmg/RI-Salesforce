# Salesforce Global Chatbot

A comprehensive Salesforce chatbot solution that provides context-aware assistance across all pages. Built with Lightning Web Components (LWC) and Apex, featuring AI integration capabilities.

## Table of Contents

- [Features](#features)
- [Components](#components)
- [Installation](#installation)
- [Configuration](#configuration)
- [Usage](#usage)
- [AI Integration](#ai-integration)
- [Customization](#customization)
- [Testing](#testing)
- [Troubleshooting](#troubleshooting)

## Features

### Core Features
- **Global Availability**: Accessible from any Salesforce page via the Utility Bar
- **Floating Action Button (FAB)**: Eye-catching button with pulse animation
- **Draggable Chat Window**: Users can reposition the chat window
- **Context Awareness**: Detects current page type, object, and record
- **Quick Actions**: Context-specific action buttons
- **Chat History**: Persisted conversations in custom object
- **AI Integration**: External AI API support (OpenAI, Anthropic, etc.)

### User Experience
- **Typing Indicator**: Visual feedback during bot processing
- **Rich Message Formatting**: Markdown support (bold, italic, links, lists)
- **User Avatars**: Personalized experience with user photos
- **Timestamps**: Clear message timing
- **Keyboard Shortcuts**: Ctrl+Space to toggle chat
- **Mobile Responsive**: Works on desktop and mobile devices
- **Dark Mode Support**: Automatic theme adaptation

### Smart Features
- **Intent Classification**: Automatic categorization of user queries
- **Record Lookup**: Search for accounts, contacts, policies
- **Navigation Help**: Guidance on finding pages
- **Data Queries**: Quick stats on user's data
- **Contextual Suggestions**: Page-specific conversation starters

## Components

### Lightning Web Components

| Component | Description |
|-----------|-------------|
| `chatbotContainer` | Main container with FAB button. Add to Utility Bar. |
| `chatbotWindow` | Draggable chat window with messages and input |
| `chatbotMessage` | Individual message bubble with rich content support |

### Apex Classes

| Class | Description |
|-------|-------------|
| `ChatbotController` | Main controller with @AuraEnabled methods |
| `ChatbotService` | Business logic, intent classification, AI integration |
| `ContextAnalyzer` | Page context detection and enrichment |

### Custom Objects

| Object | Description |
|--------|-------------|
| `Chat_History__c` | Stores conversation history per user |
| `Chatbot_Config__mdt` | Custom Metadata for configuration |

## Installation

### Prerequisites
- Salesforce DX CLI installed
- Access to a Salesforce org (scratch org or sandbox)

### Deploy to Org

1. **Clone the repository** (if not already done):
   ```bash
   git clone <repository-url>
   cd salesforce-veruna
   ```

2. **Authorize your org**:
   ```bash
   sf org login web -a myorg
   ```

3. **Deploy the chatbot components**:
   ```bash
   sf project deploy start --source-dir force-app/main/default/objects/Chat_History__c
   sf project deploy start --source-dir force-app/main/default/objects/Chatbot_Config__mdt
   sf project deploy start --source-dir force-app/main/default/customMetadata/Chatbot_Config.Default.md-meta.xml
   sf project deploy start --source-dir force-app/main/default/classes/ChatbotController.cls
   sf project deploy start --source-dir force-app/main/default/classes/ChatbotService.cls
   sf project deploy start --source-dir force-app/main/default/classes/ContextAnalyzer.cls
   sf project deploy start --source-dir force-app/main/default/lwc/chatbotMessage
   sf project deploy start --source-dir force-app/main/default/lwc/chatbotWindow
   sf project deploy start --source-dir force-app/main/default/lwc/chatbotContainer
   ```

   Or deploy everything at once:
   ```bash
   sf project deploy start --source-dir force-app
   ```

4. **Deploy test classes** (for sandbox/production):
   ```bash
   sf project deploy start --source-dir force-app/main/default/classes/ChatbotController_TEST.cls
   sf project deploy start --source-dir force-app/main/default/classes/ChatbotService_TEST.cls
   sf project deploy start --source-dir force-app/main/default/classes/ContextAnalyzer_TEST.cls
   ```

### Add to Utility Bar

1. Go to **Setup** → **App Manager**
2. Select the Lightning app you want to add the chatbot to
3. Click **Edit**
4. Go to **Utility Items (Desktop Only)**
5. Click **Add Utility Item**
6. Search for "**Salesforce Chatbot**"
7. Configure the options:
   - **Label**: Salesforce Assistant
   - **Show Backdrop Overlay**: Optional
   - **Enable Notifications**: Optional
   - **FAB Position**: bottom-right (default)
8. Click **Save**

## Configuration

### Custom Metadata Configuration

Navigate to **Setup** → **Custom Metadata Types** → **Chatbot Config** → **Manage Records**

Edit the "Default" record or create a new one:

| Field | Description | Example |
|-------|-------------|---------|
| `API_Endpoint__c` | AI API endpoint URL | `https://api.openai.com/v1/chat/completions` |
| `Model_Name__c` | AI model identifier | `gpt-4` or `claude-3-opus-20240229` |
| `Max_Tokens__c` | Maximum response length | `1024` |
| `Temperature__c` | Response randomness (0-2) | `0.7` |
| `System_Prompt__c` | AI system instructions | See below |
| `Named_Credential__c` | Named Credential API name | `OpenAI_API` |
| `Is_Active__c` | Enable this configuration | `true` |

### System Prompt Example

```
You are a helpful Salesforce assistant for Renegade Insurance. You help users navigate the system, find records, answer questions about their data, and provide guidance on using Salesforce features. 

Be concise, professional, and helpful. When providing navigation instructions, be specific about menu paths and button locations.

You have access to the current page context which tells you:
- What page the user is on
- What record they're viewing (if any)
- What object type they're working with

Use this context to provide relevant, personalized assistance.
```

### Named Credentials Setup (for AI Integration)

1. Go to **Setup** → **Named Credentials**
2. Click **New Named Credential**
3. Configure:
   - **Label**: OpenAI API (or your provider)
   - **Name**: `OpenAI_API`
   - **URL**: `https://api.openai.com`
   - **Identity Type**: Named Principal
   - **Authentication Protocol**: Password Authentication
   - **Username**: (leave blank or use a placeholder)
   - **Password**: Your API Key
4. Click **Save**

Alternatively, use External Credentials for more secure OAuth-based authentication.

## Usage

### Opening the Chatbot

1. **Click the FAB**: The floating blue button in the bottom-right corner
2. **Keyboard Shortcut**: Press `Ctrl+Space` (or `Cmd+Space` on Mac)

### Interacting with the Chatbot

**Example queries:**
- "Find account Acme Corporation"
- "How do I create a new contact?"
- "Navigate to reports"
- "How many open opportunities do I have?"
- "Show my tasks"
- "Help me send an email"

### Quick Actions

Context-specific quick action buttons appear based on the current page:
- **Account Page**: Show Policies, Show Contacts, Create Opportunity
- **Contact Page**: Show Account, Send Email
- **Policy Page**: Show Claims, Policy Details, Create Service Request
- **Home Page**: Recent Opportunities, My Tasks, Recent Policies

### Chat History

- Conversations are automatically saved per session
- Click "Clear History" to start fresh
- History is stored in the `Chat_History__c` custom object

## AI Integration

### Supported Providers

The chatbot supports any AI provider with an OpenAI-compatible API:

- **OpenAI** (GPT-4, GPT-3.5)
- **Anthropic** (Claude 3, Claude 2)
- **Azure OpenAI Service**
- **Custom endpoints**

### Request Format

The chatbot sends requests in the standard chat completions format:

```json
{
  "model": "gpt-4",
  "messages": [
    {"role": "system", "content": "System prompt..."},
    {"role": "user", "content": "User message..."}
  ],
  "max_tokens": 1024,
  "temperature": 0.7
}
```

### Fallback Mode

When AI is not configured or unavailable, the chatbot uses built-in responses for:
- Greetings
- Navigation help
- Record lookups
- Data queries
- Common help requests

## Customization

### Styling

Edit the CSS files to customize appearance:
- `chatbotContainer.css`: FAB button, backdrop, animations
- `chatbotWindow.css`: Chat window, header, input area
- `chatbotMessage.css`: Message bubbles, avatars, typing indicator

### Adding Quick Actions

Modify `ChatbotController.getQuickActions()` to add custom actions:

```apex
private static List<QuickAction> getRecordPageActions(String objectApiName, Map<String, Object> context) {
    List<QuickAction> actions = new List<QuickAction>();
    
    if (objectApiName == 'YourCustomObject__c') {
        actions.add(new QuickAction('Custom Action', 'custom_action', 'utility:custom', 'action'));
    }
    
    return actions;
}
```

### Adding Intent Handlers

Modify `ChatbotService.processMessage()` to handle new intents:

```apex
// In classifyIntent method, add new patterns
if (containsAny(lowerMessage, new List<String>{'your', 'patterns'})) {
    return 'Custom Intent';
}

// In processMessage switch statement
when 'Custom Intent' {
    result = handleCustomIntent(message, context);
}
```

### Context Enrichment

Extend `ContextAnalyzer` to include additional context:

```apex
private static List<String> getKeyFields(String objectApiName) {
    if (objectApiName == 'YourCustomObject__c') {
        fields.addAll(new List<String>{'Custom_Field__c', 'Another_Field__c'});
    }
    return fields;
}
```

## Testing

### Apex Tests

Run all tests:
```bash
sf apex run test --test-level RunLocalTests --result-format human
```

Run specific test class:
```bash
sf apex run test --class-names ChatbotController_TEST,ChatbotService_TEST,ContextAnalyzer_TEST
```

### Jest Tests (LWC)

Run Jest tests:
```bash
npm run test:unit
```

Run with coverage:
```bash
npm run test:unit:coverage
```

### Test Coverage Requirements

All Apex classes should have **100% code coverage** for production deployment.

## Troubleshooting

### Common Issues

**Chat window not appearing:**
- Verify the component is added to the Utility Bar
- Check browser console for JavaScript errors
- Ensure user has access to the LWC component

**AI responses not working:**
- Verify Named Credential is correctly configured
- Check that `Chatbot_Config__mdt` has `Is_Active__c` = true
- Review Apex debug logs for callout errors

**Messages not being saved:**
- Ensure user has CRUD permissions on `Chat_History__c`
- Check field-level security settings

**Context not detected:**
- Verify the component has access to `CurrentPageReference` wire
- Check that `recordId` and `objectApiName` are passed correctly

### Debug Logging

Enable debug logs for the `ChatbotController`, `ChatbotService`, and `ContextAnalyzer` classes to troubleshoot issues.

### Performance

- Chat history is limited to 50 records per query
- SOSL search results are limited to 5 per object
- AI callouts have a 30-second timeout

## Security Considerations

- All user inputs are sanitized before processing
- CRUD and FLS are enforced via `with sharing`
- API keys are stored in Named Credentials (not in code)
- XSS prevention in message rendering
- Session IDs are cryptographically generated

## Support

For issues or feature requests, please contact the development team or open a ticket in your project management system.

---

**Version**: 1.0.0  
**Last Updated**: 2024  
**Author**: Renegade Insurance Development Team
