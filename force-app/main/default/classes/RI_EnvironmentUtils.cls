/**
 * @description Utility class for environment detection and related operations
 * @author System
 * @date 2025-01-27
 */
public with sharing class RI_EnvironmentUtils {
    /**
     * @description Gets the environment name based on the current org
     * @return String The environment name (sandbox name if sandbox, 'production' if production)
     */
    @AuraEnabled(cacheable=true)
    public static String getEnvironmentName() {
        System.Domain d = System.DomainParser.parse(URL.getOrgDomainUrl());
        String sandboxName = d.getSandboxName();
        return sandboxName != null ? sandboxName : 'production';
    }
}
