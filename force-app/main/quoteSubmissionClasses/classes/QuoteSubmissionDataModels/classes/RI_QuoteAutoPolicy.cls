@SuppressWarnings('PMD.VariableNamingConventions')
public with sharing class RI_QuoteAutoPolicy {
    public Boolean creditCheckPermissionIndicator,
        packageIndicator;
    public PolicyCoverages coverages;

    public class PolicyCoverages {
        public String PIP,
            ADB,
            BI,
            MEDEX;
        public Double CFPB,
            MEDPM,
            PD;
        public String StackedUNDUM,
            StackedUM,
            UMPD,
            UNDUM,
            UM,
            WLBIndicator,
            FEB,
            CFPBOptions,
            AV;
    }
}