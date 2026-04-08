/**
 * @description Service class for creating general-purpose Task records on behalf of MCP callers.
 *              Validates required fields, builds the Task SObject, performs a single DML insert,
 *              and returns the inserted record.
 * @author      MCP API
 * @group       MCP API
 */
public with sharing class RI_MCPTaskService {
    /**
     * @description Strongly-typed request object deserialized from the REST body.
     *              All string fields accept raw JSON string values; date parsing is
     *              done inside createTask().
     */
    public class TaskRequest {
        public String whatId; // Policy / Account Id (optional)
        public String whoId; // Contact Id (optional)
        public String subject; // Required
        public String description; // Optional
        public String activityDate; // Required, YYYY-MM-DD
        public String priority; // Optional — defaults to "Normal"
        public String type; // Optional (Call, Email, Follow-up, etc.)
        public String status; // Optional — defaults to "Not Started"
    }

    /**
     * @description Validate, build, insert, and return a Task record.
     * @param request  Populated TaskRequest; subject and activityDate are required.
     * @return         The inserted Task record (with Id populated).
     * @throws IllegalArgumentException when required fields are missing or activityDate is unparseable.
     */
    public static Task createTask(TaskRequest request) {
        if (request == null) {
            throw new IllegalArgumentException('request must not be null');
        }
        if (String.isBlank(request.subject)) {
            throw new IllegalArgumentException('subject is required');
        }
        if (String.isBlank(request.activityDate)) {
            throw new IllegalArgumentException('activityDate is required');
        }

        Task t = new Task();

        if (String.isNotBlank(request.whatId)) {
            t.WhatId = (Id) request.whatId;
        }
        if (String.isNotBlank(request.whoId)) {
            t.WhoId = (Id) request.whoId;
        }

        t.Subject = request.subject;
        t.Description = request.description;
        t.ActivityDate = Date.valueOf(request.activityDate);
        t.Priority = String.isNotBlank(request.priority) ? request.priority : 'Normal';
        t.Type = request.type;
        t.Status = String.isNotBlank(request.status) ? request.status : 'Not Started';

        insert t;
        return t;
    }
}
