% Remove DC shift
% *********************************************************************
srateOrigFilt   = srateOrig;
RC              = 1.0/(0.1*2*pi);
dt              = 1.0/srateOrigFilt;
alpha           = RC/(RC + dt);
DC_filter_num   = [alpha -alpha];
DC_filter_den   = [1 -alpha];

% EEG
% *********************************************************************        

% FIR filter 0.5 Hz - kaiser (removes low frequency artifacts and DC offset when combined with the EGI filter)
srateOrigFilt  = srateDwn;
passFrq        = 0.5;
stopFrq        = 0.25;
passRipple     = 0.05;     
stopAtten      = 30; 
EEG_HiPassFilt = designfilt('highpassfir','PassbandFrequency',passFrq,'StopbandFrequency',stopFrq,'StopbandAttenuation',stopAtten,'PassbandRipple',passRipple,'SampleRate',srateOrigFilt,'DesignMethod','kaiser');

% FIR filter 0.5 Hz - kaiser (higher cut-off to remove sweat artifacts)
srateOrigFilt    = srateDwn;
passFrq          = 0.9;
stopFrq          = 0.6;
passRipple       = 0.05;     
stopAtten        = 30; 
EEG_HiPassFilt09 = designfilt('highpassfir','PassbandFrequency',passFrq,'StopbandFrequency',stopFrq,'StopbandAttenuation',stopAtten,'PassbandRipple',passRipple,'SampleRate',srateOrigFilt,'DesignMethod','kaiser');

% FIR filter 35 Hz - kaiser (attenuated 50 Hz perfectly)
srateOrigFilt    = srateOrig;
passFrq      = 30;
stopFrq      = 49.75;
passRipple   = 0.02;     
stopAtten    = 60; 
LoPassFilt   = designfilt('lowpassfir','PassbandFrequency',passFrq,'StopbandFrequency',stopFrq,'PassbandRipple',passRipple,'StopbandAttenuation',stopAtten, 'SampleRate',srateOrigFilt, 'DesignMethod','kaiser');         


% EOG
% *********************************************************************     

% FIR filter 0.25 Hz - kaiser (for EOG channels, preserves slow and rapid eye movements)
srateOrigFilt  = srateDwn;
passFrq        = 0.25;
stopFrq        = 0.01;
passRipple     = 0.05;     
stopAtten      = 30; 
EOG_HiPassFilt = designfilt('highpassfir','PassbandFrequency',passFrq,'StopbandFrequency',stopFrq,'StopbandAttenuation',stopAtten,'PassbandRipple',passRipple,'SampleRate',srateOrigFilt,'DesignMethod','kaiser');


% EMG
% ********************************************************************* 

% FIR filter 10 Hz - kaiser
srateOrigFilt  = srateDwn;
passFrq        = 18;
stopFrq        = 10;
passRipple     = 0.05;     
stopAtten      = 60; 
EMG_HiPassFilt = designfilt('highpassfir','PassbandFrequency',passFrq,'StopbandFrequency',stopFrq,'StopbandAttenuation',stopAtten,'PassbandRipple',passRipple,'SampleRate',srateOrigFilt,'DesignMethod','kaiser');

% FIR filter 100 Hz - kaiser (removes 100 Hz harmony of line noise)
srateOrigFilt      = srateOrig ;
passFrq        = 92;
stopFrq        = 100;
passRipple     = 0.05;     
stopAtten      = 60; 
EMG_LoPassFilt = designfilt('lowpassfir','PassbandFrequency',passFrq,'StopbandFrequency',stopFrq,'PassbandRipple',passRipple,'StopbandAttenuation',stopAtten, 'SampleRate',srateOrigFilt, 'DesignMethod','kaiser');          

% FIR filter 50 Hz notch - kaiser (removes line noise)
srateOrigFilt     = srateOrig ;
passFrq1      = 45;
stopFrq1      = 49.99;
stopFrq2      = 50.01;    
passFrq2      = 55;
stopAtten     = 60;     
EMG_NotchFilt = designfilt('bandstopfir','PassbandFrequency1',passFrq1,'StopbandFrequency1',stopFrq1,'StopbandFrequency2',stopFrq2,'PassbandFrequency2',passFrq2,'StopbandAttenuation',stopAtten,'SampleRate',srateOrigFilt,'DesignMethod','kaiser');


