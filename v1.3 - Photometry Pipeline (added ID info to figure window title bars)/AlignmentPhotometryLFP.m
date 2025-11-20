%% GOAL: Visually link Photometry Data and LFP data, 
%%       where one of the LFP channels received the start/stop pulses of the Photometry data

% NEEDED: - photometry TDT data folder
%         - photometry analysis file (optional)
%         - LFP file (containing variables sbuf and trdata)
%         - pulses from photometry system sent to a channel on the LFP recorder 

% Latest Change:        9/12/2024 Chris Krook-Magnuson (CKM): Creation
%                       9/16/2024 CKM: add conversion between indices of the two datasets. Make more generic towards picking the two points to specify the alignment
%                       10/7/2024 CKM: commenting, updating, making more robust
%                       10/11/2024 CKM: adding visual to check for false starts
%                       01/09/2025 CKM: fixed misspelling that did not effect functioning, only saving, and changed default values to more appropriate values
%                       02/25/2025 CKM: Deal with discrepancy of 1 extra Photometry pulse if all else seems to be correct
%                       03/18/2025 CKM: Added better troubleshooting plot
%                       in 3b, allow for autofixing of extra photometry
%                       pulses, bugfix for cases where input is
%                       concatenated lfp signal.

% INSTRUCTIONS
%- Run manually by using CTRL+Arrows to move up and down the code blocks and hitting CTRL+ENTER to run a code block.
%- Note that some code blocks will need manual changes made before running them - see each section headers for instructions
%- If you know that code blocks do not need any changes, you can run the whole code by hitting F5 or choosing "RUN" from the menu strip.

% Some code-blocks take a while to run. Each block will update the command window with "DONE" when it is done.

% If you run into an error, you can save the workspace at that moment by typing save('errorworkspace.mat') (or different name) and can 
% share that workspace for effective troubleshooting.


%% 1. Load data (SPECIFY INPUT FILES OR LEAVE AS '' TO BE PROMPTED TO SELECT ONE)

disp('1. Loading Data')
%> Ask user where to find data files. You can either type them below or leave at '' to be prompted
phot_filepath = '';         %> input filepath to photometry folder (needed for alignment info which is not in the analysis file)
phot_analysispath='';       %> input filepath to photometry analysis file (needed for zscore which will be used to plot)
LFP_filepath = '';          %> input filepath to raw LFP data you want aligned

% Get refences to the data files if user wanted to be prompted
if isempty(phot_filepath)
    phot_filepath=uigetdir(pwd,'Select the photometry data folder (TDT files)');
end
if isempty(LFP_filepath)
    [LFP_filename,  LFP_filedir]=uigetfile('*.mat','Select the LFP data you want aligned');
    LFP_filepath=[LFP_filedir LFP_filename];
end
if isempty(phot_analysispath)
    [phot_analysisfile,  phot_analysisdir]=uigetfile('*.mat','Select the photometry analysis file');
    phot_analysispath=[phot_analysisdir phot_analysisfile];
end

%Load in relevant data from selected files/directories
photData = TDTbin2mat(phot_filepath);   %will load in data from raw photometry recording containing epoc data for syncing         
lfpData = load(LFP_filepath);                     %will load in LFP data

if isnumeric(phot_analysisfile)
    disp(' - No Photometry Data file was selected, proceeding without.');
else
    %phanData=load(phot_analysispath);                %will load variable data containing zscore data
end

disp('1. Loading Data: DONE')


%% 2. Specify relevant channels/names (MAKE CHANGES AS NEEDED)
%There are two ways to align the data. 
%1. First option uses a synced on/off signal coming from the TTL system controlling when the photometry system is on/off. 
%   This option has low precision but is fast because there are only a few points to align.
%2. Second option uses regular pulses coming from the TTL system throughout the entire recording and uses all of these to best align the data.
%   This option may take longer but should have better precision.


disp('2. Specify channels/names to use')
Alignment=struct;
Alignment.DoAlignStartStop=0;             %> If you do not wish to run this alignment method, set Alignment.DoAlignStartStop=0
Alignment.LFP_StartStop = 3 ;             %> which LFP channel receives a TTL copy from the TDT system that starts/stops each photometry session
Alignment.phot_StartStop = 'PC1_';        %> name of the TDT->DAQ output channel that has start/stop info from 

Alignment.DoAlignPulse=1;                 %> If you do not wish to run this alignment method, set Alignment.DoAlignPulse=0
Alignment.LFP_Pulse=2;                    %> Which LFP channel receives a TTL copy of every timed pulse from the TDT sytem 
Alignment.phot_Pulse='PC3_';              %> name of the TDT->DAQ output channel that has every pulse

Alignment.phot_iso = 'x405A'             %> name of data stream used as isosbestic control. If multiple isosbestics, only type in one
                                         %  This is only used to figure out how many datapoints there are in the photometry data. Really,any datastream could do here.

disp('2. Specify channels/names to use: DONE')


%% 3. Define data parameters (AUTOMATIC - NO NEED FOR CHANGES)
disp('3. Define parameters')
Alignment.LFP_fs = lfpData.fs;                                                  % LFP sampling rate
Alignment.phot_fs = photData.streams.(Alignment.phot_iso).fs;                   % photometry sampling rate

Alignment.LFP_nData = size(lfpData.sbuf,1);                                     % number of datapoints in the LFP signal
Alignment.phot_nData = length(photData.streams.(Alignment.phot_iso).data);      % all data should have a 405 signal

LFP_datatimes = (1:Alignment.LFP_nData)/Alignment.LFP_fs;                                           % time-vector for the LFP data
phot_datatimes = (1:Alignment.phot_nData)/Alignment.phot_fs;                                        % time-vector for the photometry data

Alignment.LFP_start=datetime(datevec(lfpData.trdata(1).timestamp(1)));
Alignment.LFP_stop=datetime(datevec(lfpData.trdata(1).timestamp(end)));
Alignment.phot_start=datetime(photData.info.utcStartTime);
Alignment.phot_stop=datetime(photData.info.utcStopTime);
Alignment.WarningPulseAlign=0;
disp('3. Define parameters: DONE')


%% %> 3b Troubleshooting if it doesn't run smoothly
% THis codeblock lets you inspect the data (by plotting it) and if you notice it looks like there is noise at the start/end, you can figure out the indices and provide them below
% to ensure code only looks for pulses/start/stop waves in the range you want.
figure;plot(lfpData.sbuf);
title({'Channels of the lfp signal - check for false starts/stops that should be trimmed','if it looks like there is a part that should be ignored, use the little textbox (data tips) to find its coordinates'})
try
    %attempt to overlay pulses if already calculated
    hold on
        plot(LFP_pulse_index,lfpData.sbuf(LFP_pulse_index,Alignment.LFP_Pulse),'y.')
    hold off
catch
    %cannot so don't
end
%% %> Make changes to start/stop
Alignment.StartIndex=10000;                   %> 1=start from beginning. If other index provided, run from that index.
Alignment.StopIndex=0;                    %> 0=run until end, if index provided, then only data upto that index on the lfp track will be considered
Alignment.DoTruncatePhot=0                %> 1=if there are more photometry pulses than LFP pulses force it to ignore the last LFP pulses. 
                                          %    Note that you should only do this if it makes sense (e.g.
                                          %    - plot in 3b shows LFP was stopped earlier AND
                                          %    - discrepancy between first pulses is really low (<1s)
                                          %    - discrepancy between last pulses is large (10 x number of extra pulses)
                                          %> 0=don't override automaticallu
%% 4a.  Pulse based alignment (Automatic)
%This code-block will only do something if you specified Alignment.DoAlignPulse=1 in block 2

Alignment.WarningPulseAlign=0;
if Alignment.DoAlignPulse
    disp('4a. Run Pulse bases alignment (Alignment.DoAlignPulse=1)');
    
    %Set signal out of bounds to 0
    LFP_data_pulse=lfpData.sbuf(:,Alignment.LFP_Pulse); %Load in the pulse data on LFP system
    if Alignment.StopIndex>0
        stopat=Alignment.StopIndex;
    else
        stopat=size(LFP_data_pulse,1);
    end
    LFP_data_pulse(1:Alignment.StartIndex-1)=0;                                 %Set all values before start to 0
    LFP_data_pulse(min(size(LFP_data_pulse,1),stopat+1):end)=0;                 %Set all values after stop to 0

    Threshold_Pulse=mean(LFP_data_pulse,'omitnan')+2*std(LFP_data_pulse,'omitnan');                              %HARDCODED threshold
    LFP_pulse_index = find(and(LFP_data_pulse>Threshold_Pulse,[0 ;LFP_data_pulse(1:end-1)]<Threshold_Pulse));%indices of LFP signal
    LFP_firstpulse=LFP_pulse_index(1);                                                       %First index of LFP on pulse
    LFP_firstpulsetime=LFP_datatimes(LFP_firstpulse);                                        %Time from start of LFP at time of first pulse
    LFP_lastpulse=LFP_pulse_index(end);                                                      %Index of the last pulse on LFP 
    Alignment.LFP_npulse=numel(LFP_pulse_index);                                             %Number of pulses detected on LFP
    Alignment.LFP_pulse_index=LFP_pulse_index;
    Alignment.LFP_firstpulsetime=LFP_firstpulsetime;

    %Find first and last pulse on Phot system
    phot_pulse_time=photData.epocs.(Alignment.phot_Pulse).onset;                            %Time of Photometry pulse starts
    phot_pulse_index=round(phot_pulse_time*Alignment.phot_fs);                              %Index of Photometry pulse starts
    phot_firstpulsetime=phot_pulse_time(1);                                                 %Time from start of Phot at time of  first pulse
    phot_firstpulse=phot_pulse_index(1);                                                    %Index of the first pulse on Phot system
    phot_lastpulse=phot_pulse_index(end);                                                   %Index of the last pulse on Phot system
    Alignment.phot_npulse=numel(phot_pulse_time);                                           %Number of pulses detected on Phot system                    
    Alignment.phot_pulse_index=phot_pulse_index;
    Alignment.phot_firstpulsetime=phot_firstpulsetime;

    %Update to command window
    disp(['  - LFP system registered ' num2str(Alignment.LFP_npulse) ' pulses']);
    disp(['  - Photometry system registered ' num2str(Alignment.phot_npulse) ' pulses']);
    if Alignment.LFP_npulse~=Alignment.phot_npulse
        disp('  * WARNING: number of pulses do not match, alignment might not work or be wrong');
        Alignment.WarningPulseAlign=1;
    end
    disp(['  - LFP data collection begins at LFP time ' num2str(LFP_firstpulsetime) ' ( index ' num2str(LFP_firstpulse) ')']);
    disp(['  - Photometry data collections begins at photometry time ' num2str(phot_firstpulsetime) ' ( index ' num2str(phot_firstpulse) ')'])


    %Calculate discrepancy information
    LFPTimestampFirst = lfpData.trdata(1).timestamp(1)+LFP_firstpulsetime/(24*60*60);       %Find LFP timestamp of first pulse
    utcDate = photData.info.date;
    utcTime = photData.info.utcStartTime;
    dateTimeStr = [utcDate ' ' utcTime];
    utcDateTime = datetime(dateTimeStr, 'InputFormat', 'yyyy-MMM-dd HH:mm:ss', 'TimeZone', 'UTC');
    cstDateTime = utcDateTime;
    cstDateTime.TimeZone = 'America/Chicago'; % CST (Note: This handles daylight saving time automatically)
    PhotTimestampFirst= datenum(cstDateTime+phot_firstpulsetime/(24*60*60));                %Find Phot timestamp of first pulse
    Alignment.DiscrepancyNrPulses=[Alignment.LFP_npulse,Alignment.phot_npulse];
    Alignment.DiscrepancyFirstPulseTime=[LFPTimestampFirst, PhotTimestampFirst];
    Alignment.DiscrepancyFirstPulseDiff=(LFPTimestampFirst-PhotTimestampFirst)*(24*60*60);  %Discrepancy in seconds

    LFPTimestampLast = lfpData.trdata(1).timestamp(1)+LFP_datatimes(LFP_pulse_index(end))/(24*60*60);
    PhotTimestampLast= datenum(cstDateTime+phot_pulse_time(end)/(24*60*60));                %Find Phot timestamp of first pulse
    Alignment.DiscrepancyLastPulseTime=[LFPTimestampLast, PhotTimestampLast];
    Alignment.DiscrepancyLastPulseDiff=(LFPTimestampLast-PhotTimestampLast)*(24*60*60);  %Discrepancy in seconds
    pulseincr=median(diff(phot_pulse_time));

    disp(['  - Discrepancy between first pulses: ' num2str(Alignment.DiscrepancyFirstPulseDiff)])
    disp(['  - Discrepancy between last pulses: ' num2str(Alignment.DiscrepancyLastPulseDiff)])
    disp(['  - median time between pulses for photometry system: ' num2str(pulseincr)])
    

    %Check if there is 1 pulse discrepancy and if so, fix
    Alignment.TriedToFix=0;
    if Alignment.LFP_npulse==Alignment.phot_npulse-1
        %There is one extra photometry pulse, check if we can "explain" it

        if Alignment.DiscrepancyFirstPulseDiff <= 1
            %Remove last pulse, because timing matches better with first
            %pulse (within 1s of each other)
            Alignment.DiscrepancyStatus="Discrepancy: Remove last photometry pulse";
            Alignment.TriedToFix=1;
            phot_pulse_time=phot_pulse_time(1:end-1);

        elseif (Alignment.DiscrepancyFirstPulseDiff-pulseincr)<=1
            %Remove first pulse, because timing matches better with second
            %pulse (within 1 s of each other)
            Alignment.DiscrepancyStatus="Discrepancy: Remove first photometry pulse";
            Alignment.TriedToFix=1;
            phot_pulse_time=phot_pulse_time(2:end);
        else
            %Cannot fix, discrepancy not obviously enough explained
            Alignment.DiscrepancyStatus="Discrepancy: Off by one pulse but time difference too big to automatically adjust";
        end
    elseif Alignment.LFP_npulse~=Alignment.phot_npulse
        if Alignment.DoTruncatePhot
            %Try to correct for extra photometry pulses if they are all at the end
            if Alignment.DiscrepancyFirstPulseDiff<1 && abs(abs(Alignment.DiscrepancyLastPulseDiff-Alignment.DiscrepancyFirstPulseDiff)/pulseincr-abs((Alignment.LFP_npulse-Alignment.phot_npulse)))<1
                phot_pulse_time=phot_pulse_time(1:numel(LFP_pulse_index));
                Alignment.DiscrepancyStatus=['Discrepancy: Remove last ' num2str(numel(phot_pulse_index)-numel(LFP_pulse_index)) ' datapoints from photometry data.'];
                Alignment.TriedToFix=1;
            else
                Alignment.DiscrepancyStatus='Discrepancy is not predictable: cannot fix automatically';
                Alignment.TriedToFix=0;
            end
        else
            %Don't try to correct
            Alignment.DiscrepancyStatus="Discrepancy: Cannot automatically fix discrepancy";
        end

        
    else
        Alignment.DiscrepancyStatus="No Discrepancy";
    end
    if Alignment.TriedToFix
        %Redo photometry calculations
        disp('  * ATTEMPTED TO FIX SITUATION WHERE PHOTOMETRY SYSTEM REPORTS MORE PULSES THAN LFP')
        disp(['    Found discrepancy between first pulses of: ' num2str(Alignment.DiscrepancyFirstPulseDiff) 's'])
        disp(['    ' num2str(Alignment.DiscrepancyStatus)]);

        phot_pulse_index=round(phot_pulse_time*Alignment.phot_fs);                              %Index of Photometry pulse starts
        phot_firstpulsetime=phot_pulse_time(1);                                                 %Time from start of Phot at time of  first pulse
        phot_firstpulse=phot_pulse_index(1);                                                    %Index of the first pulse on Phot system
        phot_lastpulse=phot_pulse_index(end);                                                   %Index of the last pulse on Phot system
        Alignment.phot_npulse=numel(phot_pulse_time);                                           %Number of pulses detected on Phot system                    
        Alignment.phot_pulse_index=phot_pulse_index;
        Alignment.phot_firstpulsetime=phot_firstpulsetime;
        Alignment.WarningPulseAlign=0; %reset warning

    end


 
    % Create new time stamps where '0' is the synced onset of data collection
    % These time stamps can be used when plotting data in the same reference plot
    LFP_synced_pulse = LFP_datatimes - LFP_firstpulsetime;                               %Make time 0 the start of first pulse for LFP
    phot_synced_pulse= phot_datatimes - phot_firstpulsetime;                             %Make time 0 the start of first pulse for phot


    % Now we still need to scale the LFP-time wrt the photometry-time
    % This scale factor should be 1, if not, something fishy is going on.
    ScaleFactorPulse=(phot_pulse_time(end)-phot_pulse_time(1))/(LFP_synced_pulse(LFP_pulse_index(end))-LFP_synced_pulse(LFP_pulse_index(1)));
    LFP_synced_pulse=LFP_synced_pulse*ScaleFactorPulse;

    %Calculate linear fits between the indices of the reference frames (LFP and Photometry) based on first and last pulse
    frame_lfptophot_pulse=polyfit(LFP_pulse_index,phot_pulse_index,1); %Create linear map of ms frames to recorder frames
    frame_phottolfp_pulse=polyfit(phot_pulse_index,LFP_pulse_index,1); %Create linear map of ms frames to recorder frames
    Alignment.frame_lfptophot_pulse=frame_lfptophot_pulse;
    Alignment.frame_phottolfp_pulse=frame_phottolfp_pulse;

    LFP_TTLsynced_pulsetimes = LFP_synced_pulse(LFP_pulse_index);                  %Times of the pulses wrt LFP
    Phot_TTLsynced_pulsetimes= phot_pulse_time-phot_firstpulsetime;                %Times of pulse starts wrt photometry
    time_disparitytick = LFP_TTLsynced_pulsetimes'-Phot_TTLsynced_pulsetimes;      %Discrepancies (s) between pulses on each time scale

    %Also calculate the difference by taking the photometry timestamps and comparing them to the timestamps we get when we take the 
    LFPtoPhot_pulse=round(polyval(frame_lfptophot_pulse,LFP_pulse_index));
    phot_difs=phot_synced_pulse(LFPtoPhot_pulse)'-Phot_TTLsynced_pulsetimes;    
    
    % Show information ot screen
    disp('4a. Run Pulse bases alignment (Alignment.DoAlignPulse=1): DONE');
end


%% 4b. Start-stop wave based alignment (Automatic)
%This code-block will only do something if you specified Alignment.DoAlignStartStop=1 in block 2

Alignment.WarningStartStopAlign=0;
if Alignment.DoAlignStartStop
    disp('4b. Run start/stop based alignment (Alignment.DoAlignStartStop=1)')
    
    LFP_data_startstop = lfpData.sbuf(:,Alignment.LFP_StartStop);
    if Alignment.StopIndex>0
        stopat=Alignment.StopIndex;
    else
        stopat=size(LFP_data_startstop,1);
    end
    LFP_data_startstop(1:Alignment.StartIndex-1)=0;                                 %Set all values before start to 0
    LFP_data_startstop(min(size(LFP_data_startstop,1),stopat+1):end)=0;                 %Set all values after stop to 0



    %Identify start-stop triggers on the LFP time command stream
    Threshold_startstop = 0+1*std(LFP_data_startstop,'omitnan');                             %>This line works well for block up, block down (Start/Stop of the photometry sessions)
    LFP_startstop_index = find(and(LFP_data_startstop>Threshold_startstop,[0 ;LFP_data_startstop(1:end-1)]<Threshold_startstop));
    LFP_firststartstop = LFP_startstop_index(1);                                                % Find when (which datapoint) LFP command first flips to on - this should match the time when the photometry system sends the command.
    LFP_firststartstop_time = LFP_datatimes(LFP_firststartstop);
    Alignment.LFP_nstartstop=numel(LFP_startstop_index);
    Alignment.LFP_startstop_index=LFP_startstop_index;
    Alignment.LFP_firststartstop_time=LFP_firststartstop_time;
    LFP_laststartstop=LFP_startstop_index(end);
    LFP_laststartstop_time=LFP_datatimes(LFP_laststartstop);

    % Identify photometry timing command
    phot_startstop_time = photData.epocs.(Alignment.phot_StartStop).onset;                              % gives onset of pulses in seconds
    phot_startstop_index = round(phot_startstop_time*Alignment.phot_fs);
    phot_firststartstoptime = phot_startstop_time(1);
    phot_firststartstop = phot_startstop_index(1);
    phot_laststartstop = phot_startstop_index(end);
    Alignment.phot_nstartstop=numel(phot_startstop_time);
    Alignment.phot_startstop_index=phot_startstop_index;
    Alignment.phot_firststartstoptime=phot_firststartstoptime;

    % Create new time stamps where '0' is the synced onset of data collection
    LFP_synced_startstop = LFP_datatimes - LFP_firststartstop_time;
    phot_synced_startstop = phot_datatimes - phot_firststartstoptime;
    
    % Now we use a second time stamp that should match between both to scale properly
    ScaleFactor=(phot_startstop_time(end)-phot_startstop_time(1))/(LFP_synced_startstop(LFP_startstop_index(end))-LFP_synced_startstop(LFP_startstop_index(1)));
    LFP_synced_startstop=LFP_synced_startstop*ScaleFactor;
    
    %Update to command window
    disp(['  - LFP system registered ' num2str(Alignment.LFP_nstartstop) ' start/stop waves']);
    disp(['  - Photometry system registered ' num2str(Alignment.phot_nstartstop) ' start/stop waves']);
    if Alignment.LFP_nstartstop~=Alignment.phot_nstartstop
        disp('  * WARNING: number of start-stop waves do not match, alignment might not work or be wrong');
        Alignment.WarningStartStopAlign=1;
    end
    disp(['  - LFP data collection begins at LFP time ' num2str(LFP_firststartstop_time) ' (Index ' num2str(LFP_firststartstop) ')'])
    disp(['  - Photometry data collections begins at photometry time ' num2str(phot_firststartstoptime) ' (Index ' num2str(phot_firststartstop) ')'])

    frame_lfptophot_startstop=polyfit(LFP_startstop_index,phot_startstop_index,1); %Create linear map of ms frames to recorder frames
    frame_phottolfp_startstop=polyfit(phot_startstop_index,LFP_startstop_index,1); %Create linear map of ms frames to recorder frames
    Alignment.frame_lfptophot_startstop=frame_lfptophot_startstop;
    Alignment.frame_phottolfp_startstop=frame_phottolfp_startstop;

    disp('4b. Run start/stop based alignment (DoStartStop=1): DONE')
end

%% 5. Create figure with visualization of effectiveness of aligning the data

%Create figure
figure('Name',['Alignment Results for ' phot_filepath],'Units','Normalized','OuterPosition',[0,0,1,1]);

%Plot pulses on LFP on Recorder
sp1=subplot(4,2,[1,2]);
if Alignment.DoAlignPulse && ~Alignment.WarningPulseAlign
  plot(LFP_data_pulse,'DisplayName','Copy of pulses');
  hold on
    plot(LFP_pulse_index,LFP_data_pulse(LFP_pulse_index),'.','DisplayName','Pulses Locations detected on LFP');
    fitted_phottolfp=round(polyval(frame_phottolfp_pulse,phot_pulse_index));
    discrepancy_phottolfp_usingpulse=LFP_pulse_index-fitted_phottolfp;
    Alignment.Discrepancy_Max_pulse=max(abs(discrepancy_phottolfp_usingpulse));
    Alignment.Discrepancy_PercPerfect_pulse=100*(sum(discrepancy_phottolfp_usingpulse==0))/Alignment.phot_npulse;
    plot(fitted_phottolfp,LFP_data_pulse(LFP_pulse_index),'o','DisplayName','Pulse Locations fitted from Phot');
    xlimits=xlim;
    plot(xlimits,Threshold_Pulse*[1,1],'m','DisplayName','Used Threshold');
    legend
  hold off
  xlabel('Frames wrt LFP system');
  title({['Pulses on LFP Recorder, with identified locations overlaid, channel ' num2str(Alignment.LFP_Pulse)],Alignment.DiscrepancyStatus})
else
    if Alignment.WarningPulseAlign
        annotation('textbox','Position',sp1.Position,'String','Pulse data could not be aligned');
    else
        annotation('textbox','Position',sp1.Position,'String','Pulse data was not included (Alignment.DoAlignPulse=0)');
    end
end

sp2=subplot(4,2,3)
if Alignment.DoAlignPulse==1 && ~Alignment.WarningPulseAlign
    histogram(LFP_pulse_index-fitted_phottolfp);
    if Alignment.DoAlignStartStop && ~Alignment.WarningStartStopAlign
        hold on;
        fitted_phottolfp_usingstartstop=round(polyval(frame_phottolfp_startstop,phot_pulse_index));
        discrepancy_phottolfp_usingstartstop=LFP_pulse_index-fitted_phottolfp_usingstartstop;
        histogram(discrepancy_phottolfp_usingstartstop,'FaceColor','r');
        hold off
        Alignment.Discrepancy_Max_startstop=max(abs(discrepancy_phottolfp_usingstartstop));
        Alignment.Discrepancy_PercPerfect_startstop=100*(sum(discrepancy_phottolfp_usingstartstop==0))/Alignment.phot_npulse;
    end
    xlabel('Discrepancy (#frames)');
    ylabel('#Pulses with this discrepancy');
    title('Discrepancy (#frames) of fit at pulse starts');
else
    if Alignment.WarningPulseAlign
        annotation('textbox','Position',sp2.Position,'String','Pulse data could not be aligned');
    else
        annotation('textbox','Position',sp2.Position,'String','Pulse data was not included (Alignment.DoAlignPulse=0)');
    end
end

sp3=subplot(4,2,4)
if Alignment.DoAlignPulse
    plot(LFP_pulse_index-fitted_phottolfp);
    if Alignment.DoAlignStartStop && ~Alignment.WarningStartStopAlign
        hold on
        plot(LFP_pulse_index-fitted_phottolfp_usingstartstop,'r');
        hold off
    end
    title('Distribution of discrepancy (#frames) over time');
    xlabel('Pulse Number');
    ylabel('Discrepancy (#frames)');

else
    if Alignment.WarningPulseAlign
        annotation('textbox','Position',sp3.Position,'String','Pulse data could not be aligned');
    else
        annotation('textbox','Position',sp3.Position,'String','Pulse data was not included (Alignment.DoAlignPulse=0)');
    end
end


%Plot start-stop wave on LFP Recorder
sp3=subplot(4,2,[5 6]);
if Alignment.DoAlignStartStop && ~Alignment.WarningStartStopAlign
    plot(LFP_data_startstop,'r','DisplayName','Copy of Start-stop wave');
    hold on
        plot(LFP_startstop_index,LFP_data_startstop(LFP_startstop_index),'.','DisplayName','StartStop Wave Locations detected on LFP');
        fitted_phottolfp_startstop=round(polyval(frame_phottolfp_startstop,phot_startstop_index));
        plot(fitted_phottolfp_startstop,LFP_data_startstop(LFP_startstop_index),'o','DisplayName','StartStop Locations fitted from Phot');
        xlimits=xlim;
        plot(xlimits,Threshold_startstop*[1,1],'m','DisplayName','Used Threshold');
    hold off
    xlabel('Frames wrt LFP system')
    title(['Start-Stop wave on LFP Recorder, channel ' num2str(Alignment.LFP_StartStop)])
    
    subplot(4,2,7)
    histogram(LFP_startstop_index-fitted_phottolfp_startstop,'FaceColor','r');
    xlabel('Discrepancy (#frames)');
    ylabel('#Pulses with this discrepancy');
    title('Discrepancy (#frames) of fit at start-stop starts');
    
    subplot(4,2,8)
    plot(LFP_startstop_index-fitted_phottolfp_startstop,'r');
    title('Distribution of discrepancy (#frames) over time');
    xlabel('Start-stop wave number');
    ylabel('Discrepancy (#frames)');
end

%Save figure to file
seplocs=strfind(phot_filepath,'\');
phot_string=phot_filepath(seplocs(end)+1:end);
try
    SaveAndClosePlot(gcf,['AlignmentLFPPhot_' phot_string],2,1);
catch
    try
        SaveAndClosePlot(gcf,['AlignmentLFPPhot_' phot_string],2);    
        disp('You do not have the most recent version of SaveAndClosePlot (available on team drive) on your path.') 
    catch
       disp('It seems like you do not have the function SaveAndClosePlot. Download it from the team drive.') 
       disp('Your figure was NOT saved - save it manually from the figure menu under File')
    end
end

%% 6. Save to file
% Save the calculated conversions and some info on how it was calculated back to file.
% We'll save it to the photometry analysis file if that is available, as well as the recorder file
Alignment.LastAligned=datetime(datevec(now));       %Save current date & time
Alignment.phot_analysis_path=phot_analysispath;
Alignment.phot_path=phot_filepath;
Alignment.LFP_path=LFP_filepath;

save(LFP_filepath,'Alignment','-append')
if ~isnumeric(phot_analysisfile)
    save(phot_analysispath,'Alignment','-append')
    disp('Added the variable Alignment to the photometry analysis file.');
end
disp('Added the variable Alignment to the lfp recorder file.');



