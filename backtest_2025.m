function backtest_2025()
% Actual day-level backtest using official Litgrid public data (EUR/MWh).
% Source: https://www.litgrid.eu/en/open-data-sets/nord-pool-lithuania
% Query in UTC; use local Europe/Vilnius time for scheduling.
url='https://openapi.litgrid.eu/v1/kategorijos/elektros-energijos-kainos/801';
first=datetime(2025,1,1,'TimeZone','Europe/Vilnius'); last=first+calyears(1);
u=first; u.TimeZone='UTC'; v=last; v.TimeZone='UTC';
opts=weboptions('Timeout',90,'ContentType','json');
ts=NaT(0,1,'TimeZone','UTC'); pr=zeros(0,1);
for m=1:12
 a=first+calmonths(m-1); b=first+calmonths(m); a.TimeZone='UTC'; b.TimeZone='UTC';
 a.Format='yyyy-MM-dd''T''HH:mm:ss''Z'''; b.Format=a.Format;
 d=webread(url,'fromUtc',char(a),'toUtc',char(b),'order','asc',opts);
 assert(isstruct(d)&&isfield(d,'utc')&&isfield(d,'value'),'Unexpected Litgrid API schema');
 z=replace(string({d.utc}'),'T',' '); z=extractBefore(z,20);
 t=datetime(z,'InputFormat','yyyy-MM-dd HH:mm:ss','TimeZone','UTC');
 vals=arrayfun(@(x)str2double(string(x.value)),d); vals=vals(:)/1000;
 ts=[ts;t(:)]; pr=[pr;vals]; %#ok<AGROW>
end
[ts,ix]=sort(ts); pr=pr(ix); [ts,ix]=unique(ts,'stable'); pr=pr(ix);
keep=ts>=u & ts<v; ts=ts(keep); pr=pr(keep);
assert(~isempty(ts)&&ts(1)==u,'Missing first delivery interval');
dt=minutes(diff([ts;v])); assert(all(ismember(dt,[15 60])),'Unexpected gaps or interval durations'); assert(all(isfinite(pr)),'Missing prices');
% Expand hourly quotations into equal 15-minute periods, not invented prices.
% 15-minute quotations are retained as delivered.
qtime=NaT(sum(dt/15),1,'TimeZone','UTC'); qprice=zeros(size(qtime)); pos=1;
for i=1:numel(ts)
 n=dt(i)/15; ids=pos:pos+n-1; qtime(ids)=ts(i)+minutes(15*(0:n-1)); qprice(ids)=pr(i); pos=pos+n;
end
assert(numel(qprice)==35040,'2025 must contain 8760 physical hours');
qtime.TimeZone='Europe/Vilnius';
date=dateshift(qtime,'start','day'); days=unique(date);
P=200; H=16; capex=8000; maintenance=500; premium=10; savings=nan(numel(days),5); starts=nan(numel(days),2); gross=zeros(numel(days),1);
% Baseline, fixed staffed, fixed shared, adaptive night shared,
% adaptive day/night shared. Skip 23/25-hour DST days for uniform schedules.
for j=1:numel(days)
 c=qprice(date==days(j)); if numel(c)~=96, continue; end
 original=4*17+(1:H); fixed=4*2+(1:H); ref=P*.25*sum(c(original)); gross(j)=ref-P*.25*sum(c(fixed));
 savings(j,:)=[0,gross(j)-40,gross(j)-10,0,0]; starts(j,:)=[17,17];
 for st=0:17
  night=st<=3; daytime=st>=7;
  if ~(night||daytime), continue; end
  idx=4*st+(1:H); benefit=ref-P*.25*sum(c(idx))-premium*night;
  if night && benefit>savings(j,4), savings(j,4)=benefit;starts(j,1)=st;end
  if benefit>savings(j,5), savings(j,5)=benefit;starts(j,2)=st;end
 end
end
ok=all(isfinite(savings),2); assert(sum(ok)==363,'Expected 363 ordinary 24-hour days; DST days excluded');
assert(all(savings(ok,4)>=savings(ok,3)-1e-8)); assert(all(savings(ok,5)>=savings(ok,4)-1e-8));
names={'Baseline';'Fixed night / staffed';'Fixed night / shared';'Adaptive night / shared';'Adaptive day or night / shared'};
annual=mean(savings(ok,:),1)*300; net=annual; net(2:end)=net(2:end)-maintenance;
payback=inf(1,5);payback(net>0)=12*capex./net(net>0);
shiftDays=[0,sum(ok),sum(ok),sum(starts(ok,1)~=17),sum(starts(ok,2)~=17)]';
summary=table(names,annual',net',payback',shiftDays,'VariableNames',{'Strategy','AnnualOperatingSavingsEUR','NetAnnualSavingsEUR','PaybackMonths','ShiftDaysOf363'});
disp(summary); fprintf('Intervals %d, evaluated days %d, actual mean price %.4f ct/kWh, fixed gross annual %.2f EUR\n',numel(qprice),sum(ok),mean(qprice)*100,mean(gross(ok))*300);
out='backtest_results'; if ~exist(out,'dir'),mkdir(out);end
writetable(summary,fullfile(out,'summary.csv'));
T=table(days(ok),savings(ok,2),savings(ok,3),savings(ok,4),savings(ok,5),starts(ok,1),starts(ok,2),'VariableNames',{'Date','FixedStaffed','FixedShared','AdaptiveNight','AdaptiveAny','NightStart','AnyStart'});writetable(T,fullfile(out,'daily.csv'));
metadata=table(numel(ts),numel(qprice),sum(ok),mean(qprice)*100,mean(gross(ok))*300,'VariableNames',{'SourceIntervals','QuarterHours','EvaluatedDays','MeanCtKWh','FixedGrossAnnualEUR'});writetable(metadata,fullfile(out,'metadata.csv'));
f=figure('Visible','off','Color','w'); bar(net(2:5)); grid on; set(gca,'XTickLabel',{'Fixed staffed','Fixed shared','Adaptive night','Adaptive any'}); ylabel('Net EUR/year'); title('2025 actual daily backtest, scaled to 300 days'); exportgraphics(f,fullfile(out,'annual.png'),'Resolution',180);close(f);
f=figure('Visible','off','Color','w'); plot(days(ok),cumsum(savings(ok,2:5)),'LineWidth',1.5);grid on; ylabel('Cumulative operating benefit (EUR)');legend(names(2:5),'Location','northwest');title('2025 historical daily operating benefits (363 days)');exportgraphics(f,fullfile(out,'daily.png'),'Resolution',180);close(f);
f=figure('Visible','off','Color','w'); histogram(starts(ok,1),-0.5:1:17.5);grid on; xlabel('Start hour (17 = retain baseline)');ylabel('Days');title('Adaptive night start distribution');exportgraphics(f,fullfile(out,'starts.png'),'Resolution',180);close(f);
end
