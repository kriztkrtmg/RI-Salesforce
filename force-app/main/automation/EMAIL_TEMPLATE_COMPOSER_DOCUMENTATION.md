# Email Template Composer - Feature Documentation

## Overview

The Email Template Composer is a comprehensive email template builder integrated into the Renegade Automation system. It provides a user-friendly interface for creating dynamic email templates with merge fields, rich text editing, and real-time preview capabilities.

## Key Features

### 1. **Dynamic Merge Fields System**
- **Context-Aware Fields**: Merge fields are dynamically displayed based on:
  - **Recipient Type**: Contact (Primary Contact) or User (Primary Producer, Owner, Account Manager)
  - **Target Object Type**: Policy, Account, or System
- **Smart Field Categories**:
  - **Contact Information**: First Name, Last Name, Email, Phone, etc.
  - **User Information**: User Name, Email, Title, Department, etc.
  - **Policy Information**: Policy Number, Type, Carrier, Premium, etc.
  - **Account Information**: Account Name, Industry, Billing Address, etc.
  - **System Information**: Current Date, User Name, Organization Name, etc.

### 2. **Advanced Rich Text Editor**
- **Formatting Tools**: Bold, italic, underline, text alignment
- **Keyboard Shortcuts**: Standard shortcuts (Ctrl+B, Ctrl+I, Ctrl+U)
- **Drag & Drop**: Merge fields can be dragged directly into the editor
- **Visual Feedback**: Pills with remove buttons for inserted merge fields
- **Content Validation**: Real-time validation with field-level error messages

### 3. **Intelligent Search & Organization**
- **Real-time Search**: Filter merge fields as you type
- **Collapsible Categories**: Only one category expanded at a time
- **Friendly Labels**: Display user-friendly field names instead of technical syntax
- **Smart Defaults**: Categories start collapsed for clean interface

### 4. **Template Management**
- **Auto-Save**: Templates are saved to the "Renegade Automation Templates" folder
- **Fallback Logic**: Uses any available "Email" folder if specific folder not found
- **Template Types**: Creates text-based templates with HTML support
- **Validation**: Required field validation with inline error messages

### 5. **Preview System**
- **Real-time Preview**: See how the template looks with actual data
- **Merge Field Processing**: Converts friendly labels back to merge field syntax
- **HTML Rendering**: Full HTML support with styling and formatting
- **Template Wrapper**: Applies consistent Renegade email template wrapper

## Technical Architecture

### Frontend Components
- **`ri_EmailTemplateBuilder`**: Main template builder component
- **`ri_EmailTemplateBuilderModal`**: Modal wrapper for the builder
- **`ri_AddAutomationModal`**: Parent component managing modal states
- **`ri_CommunicationTypesSection`**: Child component triggering template creation

### Backend Services
- **`RI_EmailTemplateBuilderController`**: Apex controller handling:
  - Merge field retrieval
  - Template creation
  - Template merging for preview
  - Validation and error handling

### Data Flow
1. **User Selection**: Recipient type and target object type determine available merge fields
2. **Field Loading**: Apex controller fetches appropriate merge fields based on context
3. **Template Building**: User drags fields into rich text editor
4. **Content Processing**: Friendly labels are converted to merge field syntax
5. **Template Creation**: HTML content is saved as text template with HTML support
6. **Preview Generation**: Template is merged with sample data for preview

## User Experience Features

### 1. **Intuitive Interface**
- **Clean Design**: Modern, responsive interface
- **Visual Feedback**: Hover effects, drag indicators, validation states
- **Progressive Disclosure**: Categories start collapsed, expand as needed
- **Contextual Help**: Clear labels and instructions

### 2. **Drag & Drop Experience**
- **Visual Cues**: Cursor changes during drag operations
- **Drop Restrictions**: Only allows dropping in the rich text editor
- **Invalid Drop Handling**: Prevents drops outside the editor area
- **Pill Creation**: Inserted fields become removable pills

### 3. **Validation & Error Handling**
- **Field-Level Validation**: Errors appear directly on input fields
- **Real-time Feedback**: Validation occurs as user types
- **Clear Error Messages**: Red, bold error text for visibility
- **Required Field Indicators**: Asterisks (*) mark required fields

### 4. **Search & Discovery**
- **Instant Search**: No need to press enter or click search
- **Clear Function**: Easy way to reset search
- **Category Filtering**: Search works across all categories
- **Friendly Names**: Search by user-friendly field names

## Merge Field System

### Field Categories

#### Contact Information (Primary Contact)
- `{!recipient.FirstName}` - First Name
- `{!recipient.LastName}` - Last Name
- `{!recipient.Email}` - Email Address
- `{!recipient.Phone}` - Phone Number
- `{!recipient.MailingAddress}` - Mailing Address

#### User Information (Primary Producer/Owner/Account Manager)
- `{!recipient.Name}` - User Name
- `{!recipient.Email}` - Email Address
- `{!recipient.Title}` - Job Title
- `{!recipient.Department}` - Department
- `{!recipient.Phone}` - Phone Number

#### Policy Information
- `{!relatedTo.Name}` - Policy Number
- `{!relatedTo.VRNA__Policy_Type__c}` - Policy Type
- `{!relatedTo.VRNA__Issuing_Carrier__r.Name}` - Issuing Carrier
- `{!relatedTo.VRNA__Premium__c}` - Premium Amount
- `{!relatedTo.VRNA__Effective_Date__c}` - Effective Date

#### Account Information
- `{!relatedTo.VRNA__Account__r.Name}` - Account Name
- `{!relatedTo.VRNA__Account__r.Industry}` - Industry
- `{!relatedTo.VRNA__Account__r.BillingAddress}` - Billing Address

#### System Information
- `{!$System.TODAY}` - Current Date
- `{!$System.USER_NAME}` - Current User Name
- `{!$System.ORGANIZATION_NAME}` - Organization Name

## Template Creation Process

### 1. **Template Setup**
- User selects recipient type (Contact/User)
- User selects target object type (Policy/Account)
- System loads appropriate merge fields

### 2. **Content Creation**
- User enters template name (required)
- User enters email subject (required)
- User enters template description (optional)
- User builds email content using rich text editor

### 3. **Merge Field Integration**
- User searches for specific fields
- User drags fields into editor
- Fields appear as pills with friendly names
- User can remove fields by clicking the × button

### 4. **Preview & Validation**
- System validates required fields
- User can preview template with sample data
- System shows field-level validation errors
- User corrects any issues

### 5. **Template Saving**
- System processes content (converts friendly names to merge syntax)
- System creates text template with HTML support
- System saves to appropriate folder
- System refreshes template list
- System optionally selects newly created template

## Integration Points

### 1. **Automation System**
- Templates are created within the automation workflow
- Templates are saved to automation-specific folders
- Templates can be selected for use in automation rules

### 2. **Email System**
- Templates use standard Salesforce email template format
- Templates support HTML content and styling
- Templates work with Salesforce email delivery

### 3. **Permission System**
- Respects Salesforce field-level security
- Validates user permissions for template creation
- Uses `WITH SECURITY_ENFORCED` for data access

## Error Handling

### 1. **Validation Errors**
- **Template Name**: Required field validation
- **Email Subject**: Required field validation
- **Email Content**: Required field validation
- **Field-Level Display**: Errors appear directly on fields

### 2. **System Errors**
- **Permission Errors**: Insufficient permissions to create templates
- **Data Errors**: Invalid merge field syntax or data
- **Network Errors**: Connection issues during save
- **Folder Errors**: Missing or inaccessible template folders

### 3. **User Experience**
- **Clear Error Messages**: Descriptive error text
- **Visual Indicators**: Red borders and error text
- **Recovery Options**: Clear validation errors on input
- **Fallback Logic**: Graceful handling of missing data

## Future Enhancements

### 1. **Advanced Features**
- **Template Duplication**: Copy existing templates
- **Template Versioning**: Track template changes
- **Bulk Operations**: Create multiple templates at once
- **Template Import/Export**: Backup and restore templates

### 2. **User Experience**
- **Template Library**: Browse existing templates
- **Favorites**: Mark frequently used templates
- **Recent Templates**: Quick access to recently used templates
- **Template Sharing**: Share templates across users

### 3. **Content Features**
- **Image Upload**: Add images to templates
- **Link Management**: Insert and manage hyperlinks
- **Table Support**: Create tables in templates
- **Conditional Content**: Show/hide content based on conditions

## Technical Specifications

### 1. **Performance**
- **Lazy Loading**: Merge fields loaded on demand
- **Caching**: Merge field data cached for performance
- **Efficient Queries**: Optimized SOQL queries with security enforcement
- **Minimal DOM Updates**: Efficient rendering and updates

### 2. **Security**
- **Field-Level Security**: Respects Salesforce FLS
- **Permission Validation**: Checks user permissions
- **Data Sanitization**: Validates and sanitizes input data
- **Secure Queries**: Uses `WITH SECURITY_ENFORCED`

### 3. **Compatibility**
- **Salesforce Versions**: Compatible with current Salesforce versions
- **Browser Support**: Modern browser compatibility
- **Mobile Responsive**: Works on mobile devices
- **Accessibility**: Follows accessibility best practices

## Conclusion

The Email Template Composer provides a powerful, user-friendly solution for creating dynamic email templates within the Renegade Automation system. It combines advanced features like drag-and-drop merge fields, rich text editing, and real-time preview with a clean, intuitive interface that makes template creation accessible to all users.

The system is designed to be extensible, secure, and performant, providing a solid foundation for future enhancements while meeting current business needs for automated email communication.
