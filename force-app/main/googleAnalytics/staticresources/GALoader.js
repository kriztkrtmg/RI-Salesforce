// ga_loader.js - static resource
(function(){
    window.gaTracker = window.gaTracker || {
      initialized: false,
      measurementId: null,
      buffer: [],
      init: function(measurementId) {
        if (this.initialized) {
          // eslint-disable-next-line no-console
          console.log('@@GA already initialized, skipping init');
          return;
        }
        if (!measurementId) {
          // eslint-disable-next-line no-console
          console.warn('@@GA missing measurementId');
          return;
        }
        this.measurementId = measurementId;
        this.initialized = true;

        // eslint-disable-next-line no-console
        console.log('@@GA initializing with measurementId', measurementId);

        var s = document.createElement('script');
        s.async = true;
        s.src = 'https://www.googletagmanager.com/gtag/js?id=' + measurementId;
        document.head.appendChild(s);

        window.dataLayer = window.dataLayer || [];
        function gtag(){ window.dataLayer.push(arguments); }
        window.gtag = window.gtag || gtag;

        // disable automatic page_view to control virtual pageviews from LWC
        window.gtag('js', new Date());
        window.gtag('config', measurementId, { 'send_page_view': false });
        window.gtag('set', 'debug_mode', true);

        // flush buffer
        var self = this;
        setTimeout(function(){
          try {
            if (self.buffer.length) {
              // eslint-disable-next-line no-console
              console.log('@@GA flushing buffered items', self.buffer.length);
            }
            self.buffer.forEach(function(item){
              if (item.type === 'event') {
                window.gtag('event', item.name, item.params || {});
              } else if (item.type === 'page_view') {
                window.gtag('event', 'page_view', item.params || {});
              }
            });
            self.buffer = [];
          } catch(e) {
            // eslint-disable-next-line no-console
            console.error('@@GA flush error', e);
          }
        }, 250);
      },

      trackEvent: function(name, params) {
        if (this.initialized && window.gtag) {
          // eslint-disable-next-line no-console
          console.log('@@GA trackEvent', name, params || {});
          window.gtag('event', name, params || {});
        } else {
          // eslint-disable-next-line no-console
          console.log('@@GA buffer event', name, params || {});
          this.buffer.push({ type: 'event', name: name, params: params });
        }
      },

      trackPageView: function(params) {
        if (this.initialized && window.gtag) {
          // eslint-disable-next-line no-console
          console.log('@@GA trackPageView', params || {});
          window.gtag('event', 'page_view', params || {});
        } else {
          // eslint-disable-next-line no-console
          console.log('@@GA buffer page_view', params || {});
          this.buffer.push({ type: 'page_view', params: params });
        }
      }
    };
  })();