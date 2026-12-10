function simulate_power_cost()
% Project 7 | Gerson David Pinto Chica | KTU
% Historical seasonal mean profiles, not individual delivery-day observations.
% Source: https://kwhprice.eu/en/lithuania/hourly-analysis/2025
% Prices in ct/kWh, Europe/Vilnius, 00:00 through 23:00.
price = [6.07 7.11 6.28 5.83;7.22 6.98 5.78 6.32;6.31 6.10 5.00 5.36;5.58 5.75 4.46 5.03;5.53 5.63 4.15 5.16;6.26 6.50 4.27 5.71;8.51 9.40 5.45 8.88;11.02 11.58 6.76 12.83;14.12 12.10 7.10 16.27;15.17 9.02 5.88 13.31;13.30 6.30 4.94 10.45;12.06 4.26 3.48 8.79;10.89 3.56 2.93 8.34;11.36 3.27 2.51 8.26;11.71 3.01 2.17 8.88;12.64 3.80 2.30 9.34;13.39 4.12 2.81 10.56;15.16 5.97 3.58 12.51;15.85 10.47 5.45 15.70;14.28 13.45 8.75 16.53;12.56 14.80 11.38 16.79;10.63 14.24 12.35 12.67;9.25 10.98 10.18 9.29;7.98 9.11 7.89 7.43]/100;
names={'Winter','Spring','Summer','Autumn'}; weights=[90 92 92 91]/365; days=300; P=200; H=4; capex=8000; maintenance=500; premium=10;
base=300*ones(24,1); base(8:21)=700; original=18:21; fixed=3:6; h=(0:23)';
% Same 800 kWh service each day, 4 consecutive hours; base schedule 17-21.
% Candidate daytime windows end by 21:00; night windows 00-07 or 21-24,
% allowing wrap-around; prior-day storage/deadlines assumed feasible.
% To avoid mixed labour schedules, require all four hours night or day.
% Shared supervision costs one equivalent premium hour on a night move.
% Strategy: retain, fixed night fully staffed, fixed night shared,
% optimized night shared, optimized day/night shared.
strategies={'Baseline','Fixed night / staffed','Fixed night / shared','Best night / shared','Best day or night / shared'};
saving=zeros(4,5); startHour=zeros(4,5); shifted=zeros(4,5); profiles=zeros(24,4,5);
for s=1:4
 c=price(:,s); ref=P*sum(c(original));
 for k=1:5
  idx=original; best=0; labour=0;
  if k==2 || k==3
   idx=fixed; labour=premium*(1+3*(k==2)); best=ref-P*sum(c(idx))-labour;
  elseif k>=4
   for st=0:23
    ii=mod(st+(0:H-1),24)+1; night=all(base(ii)==300); daytime=all(base(ii)==700);
    if ~(night || (k==5 && daytime)), continue; end
    candidate=ref-P*sum(c(ii))-premium*night;
    if candidate>best+1e-9, best=candidate; idx=ii; end
   end
  end
  q=base; q(original)=q(original)-P; q(idx)=q(idx)+P;
  assert(sum(q)==sum(base) && all(q<=900) && all(q>=0));
  saving(s,k)=best; startHour(s,k)=idx(1)-1;
  shifted(s,k)=P*numel(setdiff(original,idx));
  profiles(:,s,k)=q;
 end
end
annual=days*(weights*saving); net=annual; net(2:end)=net(2:end)-maintenance;
payback=inf(size(net)); positive=net>0; payback(positive)=12*capex./net(positive);
out='results'; if ~exist(out,'dir'), mkdir(out); end
T=table(strategies',annual',net',payback','VariableNames',{'Strategy','AnnualOperatingSavingsEUR','NetAnnualSavingsEUR','PaybackMonths'});
disp(T); writetable(T,fullfile(out,'summary.csv'));
S=array2table([startHour(:,4:5),saving(:,2:5),shifted(:,5)],'VariableNames',{'BestNightStart','BestAnyStart','FixedStaffedEURday','FixedSharedEURday','BestNightEURday','BestAnyEURday','BestAnyShiftedKWhday'},'RowNames',names);
disp(S); writetable(S,fullfile(out,'seasonal.csv'),'WriteRowNames',true);
f=figure('Visible','off','Color','w'); plot(h,100*price,'LineWidth',1.8); grid on; xlabel('Local hour'); ylabel('Market price (ct/kWh)'); legend(names,'Location','northwest'); title('2025 seasonal mean price profiles'); xlim([0 23]); exportgraphics(f,fullfile(out,'prices.png'),'Resolution',180); close(f);
f=figure('Visible','off','Color','w'); stairs(0:24,[base;base(1)],'--','LineWidth',2); hold on; q=profiles(:,3,5); stairs(0:24,[q;q(1)],'LineWidth',2); grid on; xlabel('Local hour'); ylabel('Demand (kW)'); legend('Baseline','Optimized summer','Location','best'); title('Energy-conserving load relocation'); xlim([0 24]); exportgraphics(f,fullfile(out,'load.png'),'Resolution',180); close(f);
f=figure('Visible','off','Color','w'); bar(saving(:,2:5)); grid on; set(gca,'XTickLabel',names); ylabel('Operating benefit (EUR/day)'); legend(strategies(2:5),'Location','northoutside','NumColumns',2); title('Seasonal strategy comparison'); exportgraphics(f,fullfile(out,'seasonal.png'),'Resolution',180); close(f);
f=figure('Visible','off','Color','w'); bar(net(2:5)); grid on; set(gca,'XTickLabel',{'Fixed staffed','Fixed shared','Best night','Best any'}); ylabel('Net EUR/year'); title('300 operating days; EUR 500 annual maintenance'); exportgraphics(f,fullfile(out,'annual.png'),'Resolution',180); close(f);
f=figure('Visible','off','Color','w'); plot(0:5,-capex+(0:5)*net(5),'o-','LineWidth',2); yline(0,'--'); grid on; xlabel('Year'); ylabel('Cumulative cash flow (EUR)'); title('Simple undiscounted investment recovery'); exportgraphics(f,fullfile(out,'cashflow.png'),'Resolution',180); close(f);
assert(abs(sum(base)-12800)<1e-9); assert(all(saving(:,5)>=saving(:,4)-1e-9)); assert(all(saving(:,4)>=saving(:,3)-1e-9));
end
