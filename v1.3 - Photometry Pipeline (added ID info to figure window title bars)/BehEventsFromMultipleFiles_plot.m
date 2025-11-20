%In order to run this script we need:
% - completed alignment between LFP files and photometry files (potentially multiple), which is saved to the photometry analysis file
% - completed photometry analysis
% - intervals of interest [start stop] in the LFP files (for example through behavioral event analysis)

%This is adhoc code that needs to be altered specific to the run, since we will be pulling from multiple files
%It requires you to specify a number of BehEvents(i) with fields LFPfile, PhotFile, Interval, AlignAt which will then be used to load in the relevant data from the relevant files and
%combine them into a single plot.
%BehEvents can be loaded in from a xls file, or entered below using codeblocks 1a/1b/1c. Only one of those needs to be run
%Once the structure is created, you can specify plotting parameters in codeblock 4.

%Use Ctrl+up and Ctrl+down to walk between the codeblocks
%Use Ctrl+enter to run a code block

% Last Changed: 7/11/2025 CKM: Creation by adapting SyncInvestgationToPhotometry_plot
% This script requires the script: filterbyTime.m

%% 1a. Loading in the relevant Behavioral Events into a structure through a xls/xlsx file (Alternatively run 1b or 1c)
%Using excel, create a xls/xlsx file that has headers LFPFile,PhotFile,Interval,IntervalType, Ch, AlignAt and has a row for each behavioral event.
% If a single file has multiple events, include multiple rows, referencing the same file, but different intervals
% - LFPFile needs to have the full path to the LFPfile
% - PhotFIle needs to have the full path to the photometry analysis file
% - Ch is the channel containing the LFP data of interest
% - If IntervalType = frames, then Interval=[start stop] where start and stop are data indices  (preferable)
% - If IntervalType = dates, then Interval=[10:08:24,10:09:35] where the times are HH:MM:SS, separated with a , (less ideal, but will work)
% - Note that value of AlignAt is not crucial, and if you don't have one know, just use 0. You can still change alignment points later
% Then run this block to load it in

%These lines ask the user to select an xls file and then loads in the rows from that file and putt the values in the variable BehEvents
[tempfile,tempfolder]=uigetfile('*.xlsx','Select a xlsx file containing information on the behavioral events');
tempT=readtable([tempfolder tempfile]);
BehEvents=table2struct(tempT)

%The following lines adjust the input to have the format that is expected
nBehEvents=size(BehEvents,1);
for i_beh=1:nBehEvents
    if isstr(BehEvents(i_beh).Interval)
        if strcmp(BehEvents(i_beh).IntervalType,'dates')
            tempvalue=BehEvents(i_beh).Interval;
            commaloc=strfind(tempvalue,',');
            startdate=tempvalue(2:commaloc-1);
            stopdate=tempvalue(commaloc+1:end-1);
            BehEvents(i_beh).Interval=[datenum(startdate) datenum(stopdate)]
        else
            BehEvents(i_beh).Interval=str2num(BehEvents(i_beh).Interval);
        end
    end
    if isstr(BehEvents(i_beh).AlignAt)
        BehEvents(i_beh).AlignAt=str2num(BehEvents(i_beh).AlignAt);
    end
    if isstr(BehEvents(i_beh).Ch)
        BehEvents(i_beh).Ch=str2num(BehEvents(i_beh).Ch);
    end
end


%% 1b. Get prompted to select matching files until done (alternatively run 1a or 1c)
%Run this codeblock and it will ask you for the info for each behavioral event (lfp file, photometry file, [start stop] indices and Align value and channel.
%If you don't know a value of AlignAt you could just pick 0 for now. You can adapt alignment at later stage. Once you entered in all your files, hit cancel when asked to select a
%file to tell it to stop asking
KeepGoing=true
BehEvents=struct;
i_beh=1;
while KeepGoing
    [tempfile tempfolder]=uigetfile('*.mat',[num2str(i_beh) ': Select LFP file']);
    if isstr(tempfile)
        BehEvents(i_beh).LFPFile=[tempfolder tempfile];
    elseif tempfile==0
        KeepGoing=false
    end

    if KeepGoing
        [tempfile tempfolder]=uigetfile([tempfolder '*.mat'],[num2str(i_beh) ': Select matching photometry analysis file']);
        if isstr(tempfile)
            BehEvents(i_beh).PhotFile=[tempfolder tempfile];
        elseif tempfile==0
            KeepGoing=false
        end
    end
    if KeepGoing
        tempvalue=inputdlg([num2str(i_beh) ': What is the interval of the event in form [Start, Stop] where Start/Stop are frame indices of the LFP file?']);
        tempvalue=tempvalue{1};
        if strcmp(tempvalue(1:4),'date')
            tempvalue=tempvalue(5:end);
            commaloc=strfind(tempvalue,',');
            startdate=tempvalue(2:commaloc-1);
            stopdate=tempvalue(commaloc+1:end-1);
            BehEvents(i_beh).Interval=[datenum(startdate) datenum(stopdate)]
            BehEvents(i_beh).IntervalType='dates';
        else
            BehEvents(i_beh).Interval=str2num(tempvalue{1})
            BehEvents(i_beh).IntervalType='frames';
        end

        tempvalue=inputdlg([num2str(i_beh) ': What is the additional point of alignment (index) (you can pick 0 if you do not wish to specify)?']);
        BehEvents(i_beh).AlignAt=str2num(tempvalue{1})

        tempvalue=inputdlg([num2str(i_beh) ': Which channel of the LFP signal contained the data of interest?']);
        BehEvents(i_beh).Ch=str2num(tempvalue{1})
    end
    i_beh=i_beh+1;      %go to next row/entry
end
clear tempvalue commaloc startdate stopdate tempfile tempfolder
disp('DONE');
BehEvents


%% 1c. Loading in the relevant Behavioral Events into a structure manually (alternatively run 1a or 1b)
%Another way to load in the data is to copy paste the relevant code below as many times as you need it and make changes that way
BehEvents=struct;           %Initialize a structure to be used

%Copy-paste the lines below for each of your behavioral events, but adjust i_beh to 2,3,4...etc so that each row is a different event
i_beh=1;
BehEvents(i_beh).LFPFile='';                    %the full path of the LFP file
BehEvents(i_beh).PhotFile='';                   %the full path of the photometry analysis file
BehEvents(i_beh).Interval=[0 10,000];           %the interval of the event IN FRAME INDICES wrt the LFP signal
BehEvents(i_beh).IntervalType='frames';     
BehEvents(i_beh).AlignAt=5000;                  %a point of interest (frame index) for example, the moment that te seizure became visible in video
                                                %you could pick 0 for now. you can always adjust later
BehEvents(i_beh).Ch=2;                          %The channel of the LFP signal containing the data of interest

%These lines are only necessary if you want to be prompted to select the files rather than typing them above.
if isempty(BehEvents(i_beh).LFPFile)
    [tempfile,tempfolder]=uigetfile('*.mat','Select LFP file');
    BehEvents(i_beh).LFPFile=[tempfolder tempfile];
end
if isempty(BehEvents(i_beh).PhotFile)
    [tempfile,tempfolder]=uigetfile('*.mat','Select Photometry Analysis file');
    BehEvents(i_beh).PhotFile=[tempfolder tempfile];
end







%% 2. AUTOMATICALLY LOAD INFORMATION THAT WE'LL USE FROM EACH FILE
%We will add to the structure BehEvents all the relevant bits of data. All loaded in data will be translated so that StartOfEvent=time 0
%Optionally, We can already truncate the data and adjust the used framerate (by downsampling) to reduce the amount of space each variable takes.
%For this use the parameters below. Note that this affects which portion of the data is read in, so you cannot get it back by zooming/panning later. 
%Make sure to load in as much as you'll possibly need.

%> Truncate and Downsample Parameters
ContextLoad=[-120 240]          %> How many s prior to start of event and post start of event to load in, so both are wrt START OF EVENT
                                % [] to load in all
FSDownsampleLoad=250;            %> Downsample the data to this frequency on loading. 
                                % [] to keep original sampling rates


%The rest of the code in this block will run automatically
%Loop over all behavioral events extracting the data around the event
nBehEvents=max(size(BehEvents));
for i_beh=1:nBehEvents
    
    disp(['Currently analyzing beh event ' num2str(i_beh) '/' num2str(nBehEvents)]);
    LFPDataFile=BehEvents(i_beh).LFPFile;                                            %get LFP file name
    PhotometryAnalysisFile=BehEvents(i_beh).PhotFile;                                %get photometry file name
    EventsLFP=BehEvents(i_beh).Interval;                                             %get interval of event wrt indices of event
    Ch=BehEvents(i_beh).Ch;                                                          %Channel of LFP signal for current event

    disp('Loading information from files...')
    %load in LFP data
    load(LFPDataFile,'sbuf','fs');                                                    %Load in data from LFP Analysis File
    lfpdata=sbuf(:,Ch);                                                               %Extract just the data for the current channel of interest
    lfpfs=fs;
    clear sbuf fs;

    %Check if we need to convert date-stamps to indices
    if strcmp(BehEvents(i_beh).IntervalType,'dates')
        load(LFPDataFile,'trdata');  
        startfile=trdata(1).timestamp(1);
        startfile=datevec(startfile);
        startfile=startfile(4)*3600+startfile(5)*60+startfile(6);

        tempstart=datevec(EventsLFP(1));tempstart=round(lfpfs*(tempstart(4)*3600+tempstart(5)*60+tempstart(6)-startfile));
        tempstop=datevec(EventsLFP(2));tempstop=round(lfpfs*(tempstop(4)*3600+tempstop(5)*60+tempstop(6)-startfile));
        BehEvents(i_beh).IntervalType=['frames, converted from: ' num2str(EventsLFP)];
        EventsLFP=[tempstart tempstop];
        BehEvents(i_beh).Interval=EventsLFP;
        
    end
 
    %Set start of event to time=0
    lfptime=(0:numel(lfpdata)-1)*(1/lfpfs);                                              %Time vector for lfp data, as #s since start of LFP recording
    offsetstart=lfptime(BehEvents(i_beh).Interval(1));                                   %Apply this offset to all data so that start of event is aligned
    offsetstop=lfptime(BehEvents(i_beh).Interval(2))-offsetstart;                        %#s till stop of event as measured from start=0
    offsetalign=0;
    if ~isempty(BehEvents(i_beh).AlignAt)
        if BehEvents(i_beh).AlignAt~=0 && ~isnan(BehEvents(i_beh).AlignAt)
            offsetalign=lfptime(BehEvents(i_beh).AlignAt)-offsetstart;
        end
    end
    
    lfptime=lfptime-offsetstart;
    BehEvents(i_beh).offsetstart=0;                     %#s since start of event (0 by definition)
    BehEvents(i_beh).offsetstop=offsetstop;             %#s since start of event
    BehEvents(i_beh).offsetalign=offsetalign;            %#s since start of event

    %See if we want to reduce the amount of data we save
    if ~isempty(ContextLoad)
        [lfptime,lfpdata]=filterByTime(lfptime,lfpdata,ContextLoad(1),ContextLoad(2));
    end
    if ~isempty(FSDownsampleLoad)
        if isempty(ContextLoad)
            newlfptime=((1/FSDownsampleLoad)*ceil(lfptime(1)/(1/FSDownsampleLoad)):(1/FSDownsampleLoad):(1/FSDownsampleLoad)*floor(lfptime(end)/(1/FSDownsampleLoad)));
        else
            newlfptime=(ContextLoad(1):(1/FSDownsampleLoad):ContextLoad(2));
        end
        lfpdata=interp1(lfptime,lfpdata,newlfptime);
        lfptime=newlfptime;
    end

    nlfpdata=numel(lfpdata);
    BehEvents(i_beh).lfpfs=lfpfs;
    BehEvents(i_beh).lfpdata=lfpdata;
    BehEvents(i_beh).lfptime=lfptime;
    clear lfpdata;

    %Load in photometry data 
    load(PhotometryAnalysisFile,'data','Streams','Sets','index','Alignment','epocs');         %Load in data from Photometry Analysis File

    %Find signals present in the photometry analysis file, taking into consideration
    %there may be more than 1 signal for a given set (since sets are defined by their isosbestic / name/ location)
    AllSets=Sets.Signals;
    AllSignals=[];
    nSets=size(AllSets,2);
    for iSets=1:nSets
        CurrentSet=AllSets{iSets};
        AllSignals=[AllSignals CurrentSet];
    end
    nSignals=numel(AllSignals);
    AllSignals=Streams.Names(AllSignals);                   %Store cell array of the actual names
    BehEvents(i_beh).AllSignals=AllSignals;                 %All available signals in the photometry analysis file


    %Add segments, extracted from iso control channel
    photdata=struct;
    for i_signal=1:nSignals
        signal=AllSignals{i_signal};
        controlchannel=Streams.Names{Streams.IsoReference(index.(signal))};     %Control matching the signal
        segments=data.(controlchannel).segments;                                %Segments for this data set
        photdata.(signal).segments=segments;                                    %Store it with the signal of interest
        photdata.(signal).zscore=data.(signal).zscore;                          %Load in the zcore data
    end
    photfs=round(data.(AllSignals{1}).fs);                                     %Extract sampling rate of photometry data (which should be same for each signal)
    BehEvents(i_beh).photsfs=photfs;

    %Obtain the alignment linear fit from lfp data to photometry data.
    %We will use this to obtain the photometry indices for the start and stop of each event. From there, we use the photfs to find the other indices.
    if isfield(Alignment,'frame_lfptophot_pulse')
        Align=Alignment.frame_lfptophot_pulse;
        AlignBack=Alignment.frame_phottolfp_pulse;
    elseif isfield(Alignment,'frame_lfptophot_wave')
        Align=Alignment.frame_lfptophot_wave;
        AlignBack=Alignment.frame_phottolfp_wave;
    end
    
    %Check the range of time from photometry wrt lfp
    nphotdata=numel(photdata.(AllSignals{1}).zscore);                                %Number of datapoints in photometry recording
    phottimefirst=round(polyval(AlignBack,1));                                  %Index wrt LFP of first photometry index
    phottimelast=round(polyval(AlignBack,nphotdata));                           %Index wrt LFP of last photometry index
    phottime=linspace(phottimefirst,phottimelast,nphotdata)/lfpfs;             %Linear space of time (s) wrt start of LFP recording
                                                                                %At this point, plotting photdata wrt phottime and lfpdata wrt lfptime will 
                                                                                %assure they are synced and can zoom together
                                                                                %CORRECTED ON 6/10/2025, MUST BE WRT lfpfs and not photfs
    phottime=phottime-offsetstart;                                              %Adjust time so that start of event=0
    for i_signal=1:nSignals
        signal=AllSignals{i_signal};
        %Whether or not we want to downsample or crop, we want to make sure photometry datapoints are synced with same time as lfp for ease
        photdata.(signal).zscore=interp1(phottime,photdata.(signal).zscore,lfptime);
    end
    BehEvents(i_beh).PhotData=photdata;
    disp('Loading information from files: DONE')
    clear photdata phottime data
end


%% 3. OPTIONALLY SAVE BehEvents
%You can save the variable BehEvents to file, so you can load it in in the future and not have to repeat steps 1-2 for this analysis
%On future runs, just double click the file to load in the values and run the plots from here.
%Note that depending on downsample value and context chosen, these are LARGE FILES since they contain all relevabt info from all the files they loaded. Delete them if you don't need them.

save(['BehEvents__' datestr(now,'yyyy_mm_dd__HH_MM_SS') '.mat'],'BehEvents','nBehEvents','-v7.3');


%% 4. %> Specify figure settings
%Once you make changes below, run this codeblock (Ctrl+Enter) and then rerun the figure generating codeblocks below it
EventsToPlot=[];          %> Which events do you want to plot
                          %[] plots all available
                          %[1,2,4] only plots 1,2, and 4 for example
Signals={};               %> Which photometry signals do you want to plot?
                          %{} plots all available
                          %{'x465A','x560D'} only plots these two
Alignment='stop'         %> How to align the different traces
                          % 'start' will take the start of the events and align make that time=0
                          % 'stop' will take the stop of the events and aliign making that time=0
                          % 'align' will take the values of AlignAt and make that time=0
                          % [30000 50000 90000] (which must be of length equal to the number of beh events, not just eventstoplot, but ALL the events included) will take those custom indices for alignment
DoSavePlots=2;            % Do we want to save the plots? See SaveAndClosePlots for what each number means. 2=save as png only, 3=save as fig AND png
ContextPlot=[];     % Which data to plot and save to file (wrt current alignment chosen, which is time=0). 
                          %[] to pick largest possible context

%> The colors specified below will be used in the each-signal figure, but not in the overlay. In the overlayplot, traces will be color coded to the original LFP traces
PlotColors.('x560D')='g'; %> Specify color used for each signal. Add more below if you have additional signals
PlotColors.('x465A')='r'; %> Specify color used for each signal. Add more below if you have additional signals
PlotColors.Event='y';     %> Specify the color of the event line

%> The following settings ARE NOT YET USED. NO NORMALIZATION IS BUILT IN AT THE MOMENT
time_base=10;                            %> #s of baseline period, PRIOR to start of event and prior to grace period, must not contain previous event
time_grace=1;                            %> #s after baseline period but before start of event
time_post_start=10;                      %> #s after frame of interest we want to look at


%The rest of this codeblock runs automatically and does not need changes

% Figure out which events to include in the plot
if isempty(EventsToPlot)
    EventsToPlot=1:nBehEvents;
    nEvents=nBehEvents;
else
    nEvents=numel(EventsToPlot)                          

end

%Check which signals we actually want to show in the plot
if isempty(Signals)
    %Do all signals present since user did not specify any signals
    Signals=BehEvents(1).AllSignals;
    nSignals=size(Signals,2);
elseif isstr(Signals)
    Signals={Signals};
    nSignals=1;
else
    %Only do specified signal(s)
    nSignals=size(Signals,2);
end

%Check how to align the plots. The offset created below will be used to adjust the plots to align around different values. alignmentoffset is measured in s since start event
if isstr(Alignment)
    if strcmp(Alignment,'start')
        alignoffset=[BehEvents.offsetstart];       %get the start-stop pairs
    elseif strcmp(Alignment,'stop')
        alignoffset=[BehEvents.offsetstop];       %get the start-stop pairs
    elseif strcmp(Alignment,'align')
        alignoffset=[BehEvents.offsetalign];
    end
else
    tempvalues=[BehEvents.Interval];    %get indices of [start stop] pairs
    tempvalues=tempvalues(1:2:end);     %extract only start
    alignoffset=(Alignment-tempvalues)./[BehEvents.lfpfs]; %#s since start
end

%First loop over all events just to see what the biggest offset will be and what timescale we want to use
%It is important all datasets have the same domain in order to properly export aligned columns (aligned to same time).
%So we'll use interpolate with a set time-x which will force all data to have that size
intervalstart=Inf;
intervalstop=-Inf;
for i_e=1:nEvents
    i_beh=EventsToPlot(i_e);                          %Index of the behavioral event we want to plot
    currenttitle=BehEvents(i_beh).LFPFile;            %Get the LFP file name as a referece
    seploc=strfind(currenttitle, filesep);            %Find the \ symbol so we can just extract the filename ignoring the directory
    currenttitle=[currenttitle(seploc(end)+1:end) '   ' num2str(BehEvents(i_beh).Interval)];  %Create title from filename and interval chosen
    thisalignoffset=alignoffset(i_beh);                             %Number of seconds corresponding to alignment index

    %Adjust the portion plotted
    lfpx=BehEvents(i_beh).lfptime-thisalignoffset;
    intervalstart=min(intervalstart,min(lfpx));
    intervalstop=max(intervalstop,max(lfpx));
end
contextx=intervalstart:lfpx(2)-lfpx(1):intervalstop+(lfpx(2)-lfpx(1));        %This is the time component we will use for this dataset, which is all encompassing
if isempty(ContextPlot)
else
    contextx=floor(ContextPlot(1)):lfpx(2)-lfpx(1):ceil(ContextPlot(2))+(lfpx(2)-lfpx(1));
end



%% 5. Create figure that includes LFP traces followed by each of the photometry signals of interest
%No need to change anything in this block. Just run it.
figure('Name','Behavioral Events');
nr=(1+nSignals)*nEvents;                            %Number of rows (1 for each beh event)
nc=1;                                               %Number of columns of plots
sp_each=[];
DataForExport=[];
DataLabels={'time'};


%Loop over all behavioral events, and for each plot lfp trace and photometry signal 
for i_e=1:nEvents
    
    i_beh=EventsToPlot(i_e);                          %Index of the behavioral event we want to plot
    currenttitle=BehEvents(i_beh).LFPFile;            %Get the LFP file name as a referece
    seploc=strfind(currenttitle, filesep);            %Find the \ symbol so we can just extract the filename ignoring the directory
    currenttitle=[currenttitle(seploc(end)+1:end) '   ' num2str(BehEvents(i_beh).Interval)];  %Create title from filename and interval chosen
    thisalignoffset=alignoffset(i_beh);                             %Number of seconds corresponding to alignment index

    %Adjust the portion plotted
    lfpx=BehEvents(i_beh).lfptime-thisalignoffset;
    lfpy=BehEvents(i_beh).lfpdata;
    lfpy=interp1(lfpx,lfpy,contextx);

    %Update the export data table with lfp trace
    i_dfe=i_e+1;                        
    DataForExport(:,i_dfe)=lfpy';
    DataLabels{i_dfe}=['Event ' num2str(i_beh) ' LFP'];

    %Create plot of LFP signalf for current signal
    sp_each((1+nSignals)*(i_e-1)+1)=subplot(nr,nc,(1+nSignals)*(i_e-1)+1);                                          %Pick which subplot to use
    plot(contextx,lfpy);                                                                                            %Plot the LFP data trace 
    hold on
        plot([BehEvents(i_beh).offsetstart BehEvents(i_beh).offsetstop]-thisalignoffset,[0 0],PlotColors.Event,'LineWidth',2);   %Overlay yellow line indicating the interval
    hold off
    title(currenttitle);
    xlabel('Time (s)')

    %Create plot of the photometry signals
    %Loop over all signals we want to plot
    for i_s=1:nSignals
        thissignal=Signals{i_s};
        try
            thiscolor=PlotColors.(thissignal);
        catch
            thiscolor='b';
        end

        
        photy=interp1(lfpx,BehEvents(i_beh).PhotData.(thissignal).zscore,contextx);                 %Load in the photometry data
        sp_each((1+nSignals)*(i_e-1)+1+i_s)=subplot(nr,nc,(1+nSignals)*(i_e-1)+1+i_s);              %Pick which subplot to use
        plot(contextx,photy,thiscolor)                                                                  %Plot the zscore data for current signal
        hold on
            plot([BehEvents(i_beh).offsetstart BehEvents(i_beh).offsetstop]-thisalignoffset,[0 0],PlotColors.Event,'LineWidth',2);       %Overlay yellow line indicating the interval
        hold off
        title([thissignal '  -  ' currenttitle]);

        %Update the export data table with current signal
        i_dfe=1+nEvents*(i_s)+i_e;
        DataForExport(:,i_dfe)=photy';
        DataLabels{i_dfe}=['Event ' num2str(i_beh) thissignal];
    end
end

DataForExport(:,1)=contextx';                                                               %Add the time column as the first column
dataCell = [DataLabels; num2cell(DataForExport)];                                           %Create structure to write to excel
writecell(dataCell, ['myData_' datestr(now,'yyyy_mm_dd__HH_MM_SS')  '.xlsx']);              % Write to Excel

%Make all plots scale together in the x-direction
linkaxes(sp_each,'x')
if ~isempty(ContextPlot)
    xlim(ContextPlot)
end

if DoSavePlot
    disp('Saving to file as png and/or fig as specified to subdirectory BoutPlots')
    FigureName=datestr(now,'yyyy_mm_dd__HH_MM_SS');
    try
        SaveAndClosePlot(gcf,['BoutPlots\behlfpphotfig_each_' FigureName ],DoSavePlots,1)
    catch
        if ~exist('BoutPlots','dir')
            mkdir('BoutPlots')
        end
        SaveAndClosePlot(gcf,['BoutPlots\behlfpphotfig_each_' FigureName ],DoSavePlots,1)
    end
    disp('Saving to file: DONE')
end


%% 6. Figure that has individual LFP but overlay for the photometry

figure('Name','Behavioral Events');
nr=nEvents+nSignals;                            %Number of rows (1 for each beh event)
nc=1;                                               %Number of columns of plots
cm=lines;                             %Specify the colors used for the various lfp plots
sp_overlay=[];
DataForExport=[];
DataLabels={'Time'};

%Loop over all behavioral events, and for each plot lfp trace and photometry signal 
for i_e=1:nEvents
    
    i_beh=EventsToPlot(i_e);                          %Index of the behavioral event we want to plot
    currenttitle=BehEvents(i_beh).LFPFile;            %Get the LFP file name as a referece
    seploc=strfind(currenttitle, filesep);            %Find the \ symbol so we can just extract the filename ignoring the directory
    currenttitle=[currenttitle(seploc(end)+1:end) '   ' num2str(BehEvents(i_beh).Interval)];  %Create title from filename and interval chosen
    thisalignoffset=alignoffset(i_beh);

    %Create plot of LFP signalf for current signal
    sp_overlay(i_e)=subplot(nr,nc,i_e);
    lfpx=BehEvents(i_beh).lfptime-thisalignoffset;
    lfpy=interp1(lfpx,BehEvents(i_beh).lfpdata,contextx);
    plot(contextx,lfpy,'Color',cm(i_e,:))
    hold on
        plot([BehEvents(i_beh).offsetstart BehEvents(i_beh).offsetstop]-thisalignoffset,[0 0],PlotColors.Event,'LineWidth',2);      %Overlay yellow line indicating the interval
    hold off
    title(currenttitle);
    xlabel('Time (s)')

    %Update the export data table with lfp trace
    i_dfe=i_e+1;                        
    DataForExport(:,i_dfe)=lfpy';
    DataLabels{i_dfe}=['Event ' num2str(i_beh) ' LFP'];

    %Create plot of the photometry signals
    %Loop over all signals we want to plot
    for i_s=1:nSignals
        thissignal=Signals{i_s};
        sp_overlay(nEvents+i_s)=subplot(nr,nc,nEvents+i_s);                         %Pick which subplot to use
        photy=interp1(lfpx,BehEvents(i_beh).PhotData.(thissignal).zscore,contextx); %Get signal reduced to area of interest

        %Update the export data table with current signal
        i_dfe=1+nEvents*(i_s)+i_e;
        DataForExport(:,i_dfe)=photy';
        DataLabels{i_dfe}=['Event ' num2str(i_beh) thissignal];

        hold on
            %Figure out normalization
            plot(contextx,photy,'Color',cm(i_e,:))                   %Plot the zscore data for current signal
        hold off
        title([thissignal '  -  overlay']);
    end
end
linkaxes(sp_overlay,'x')

DataForExport(:,1)=contextx';                                                               %Add the time column as the first column
dataCell = [DataLabels; num2cell(DataForExport)];                                           %Create structure to write to excel
writecell(dataCell, ['myData_' datestr(now,'yyyy_mm_dd__HH_MM_SS')  '.xlsx']);              % Write to Excel


if DoSavePlot
    disp('Saving to file as png and/or fig as specified to subdirectory BoutPlots')
    FigureName=datestr(now,'yyyy_mm_dd__HH_MM_SS');
    try
        SaveAndClosePlot(gcf,['BoutPlots\behlfpphotfig_overlay_' FigureName ],DoSavePlots,1)
    catch
        if ~exist('BoutPlots','dir')
            mkdir('BoutPlots')
        end
        SaveAndClosePlot(gcf,['BoutPlots\behlfpphotfig_overlay_' FigureName ],DoSavePlots,1)
    end
    disp('Saving to file: DONE')
end






