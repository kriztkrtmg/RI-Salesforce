/**
 * @description Data Transfer Object (DTO) for Agent Bio API generation requests.
 *              Represents the request payload sent to the Oracle's Agent Bio API.
 *
 * @author Niroj Poudel
 */
public with sharing class RI_OracleAgentBioPayload {
    public enum FormatType {
        paragraph,
        bullet
    }

    public enum ToneType {
        professional,
        trustworthy,
        concise,
        approachable,
        conversational
    }

    public enum FocusAreaType {
        experience,
        states,
        carriers,
        licenses,
        specialties
    }

    public String npn { get; private set; }
    public ToneType tone { get; private set; }
    public String length { get; private set; }
    public FocusAreaType[] focusAreas { get; private set; }
    public FormatType format { get; private set; }
    public String templateVersion { get; private set; }
    public Boolean regenerate { get; set; }

    public RI_OracleAgentBioPayload(String npn) {
        this.npn = npn;
        this.tone = ToneType.professional;
        this.length = 'medium';
        this.format = FormatType.paragraph;
        this.focusAreas = new List<FocusAreaType>(FocusAreaType.values());
        this.regenerate = false;
        this.templateVersion = 'v1';
    }

    public void setTone(String value) {
        if (String.isBlank(value))
            return;
        try {
            this.tone = ToneType.valueOf(value.toLowerCase());
        } catch (System.NoSuchElementException e) {
            throw new RI_OracleException('Invalid value for tone type: ' + value);
        }
    }

    public void setLength(String value) {
        if (String.isBlank(value))
            return;
        String normalized = value.toLowerCase();
        if (normalized == 'short' || normalized == 'medium' || normalized == 'long') {
            this.length = normalized;
        } else {
            throw new RI_OracleException('Invalid value for length type: ' + value);
        }
    }

    public void setFormat(String value) {
        if (String.isBlank(value))
            return;
        try {
            this.format = FormatType.valueOf(value.toLowerCase());
        } catch (System.NoSuchElementException e) {
            throw new RI_OracleException('Invalid value for format type: ' + value);
        }
    }

    public void setFocusAreas(List<String> values) {
        if (values == null || values.isEmpty())
            return;
        this.focusAreas = new List<FocusAreaType>();
        for (String value : values) {
            try {
                this.focusAreas.add(FocusAreaType.valueOf(value.toLowerCase()));
            } catch (System.NoSuchElementException e) {
                throw new RI_OracleException('Invalid value for focusArea type: ' + value);
            }
        }
    }

    public void setTemplateVersion(String value) {
        if (String.isBlank(value))
            return;
        String normalized = value.toLowerCase();
        if (normalized == 'v1' || normalized == 'v2') {
            this.length = normalized;
        } else {
            throw new RI_OracleException('Invalid value for template version: ' + value);
        }
    }
}
