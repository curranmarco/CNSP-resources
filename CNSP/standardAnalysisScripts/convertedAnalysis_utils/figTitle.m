function figTitle(str)
%FIGTITLE  Title across the whole figure (works in MATLAB and Octave).
%   Moves the existing axes down a little so the title does not overlap them.
    ax = findobj(gcf,'type','axes');
    for k = 1:length(ax)
        p = get(ax(k),'Position');
        set(ax(k),'Position',[p(1), p(2)*0.93, p(3), p(4)*0.93]);
    end
    annotation('textbox',[0 0.955 1 0.045],'String',str,'EdgeColor','none', ...
        'HorizontalAlignment','center','FontWeight','bold','FontSize',12,'Interpreter','none');
end
