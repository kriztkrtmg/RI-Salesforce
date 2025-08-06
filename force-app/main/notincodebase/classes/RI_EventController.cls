public with sharing class RI_EventController {
    
    @AuraEnabled
    public static void createEvent(Map<String, Object> eventData) {
        try {
            Event newEvent = new Event();
            
            // Map the event data to the Event object
            if (eventData.containsKey('Subject')) {
                newEvent.Subject = (String) eventData.get('Subject');
            }
            
            if (eventData.containsKey('StartDateTime')) {
                String startDateTimeStr = (String) eventData.get('StartDateTime');
                if (String.isNotBlank(startDateTimeStr)) {
                    newEvent.StartDateTime = Datetime.valueOf(startDateTimeStr.replace('T', ' '));
                }
            }
            
            if (eventData.containsKey('EndDateTime')) {
                String endDateTimeStr = (String) eventData.get('EndDateTime');
                if (String.isNotBlank(endDateTimeStr)) {
                    newEvent.EndDateTime = Datetime.valueOf(endDateTimeStr.replace('T', ' '));
                }
            }
            
            if (eventData.containsKey('Location')) {
                newEvent.Location = (String) eventData.get('Location');
            }
            
            if (eventData.containsKey('Description')) {
                newEvent.Description = (String) eventData.get('Description');
            }
            
            if (eventData.containsKey('WhatId')) {
                newEvent.WhatId = (String) eventData.get('WhatId');
            }
            
            // Set default values if not provided
            if (newEvent.StartDateTime == null) {
                newEvent.StartDateTime = Datetime.now();
            }
            
            if (newEvent.EndDateTime == null) {
                newEvent.EndDateTime = newEvent.StartDateTime.addHours(1);
            }
            
            insert newEvent;
            
        } catch (Exception e) {
            throw new AuraHandledException('Error creating event: ' + e.getMessage());
        }
    }
}