import React from 'react';
import { Link } from 'react-router-dom';
import {
  CalendarIcon,
  DashboardGridIcon,
  MenuLinesIcon,
  SparklePlusIcon,
  TasksCircleIcon,
} from './Icons';

export type TabKey = 'home' | 'tasks' | 'ai' | 'calendar' | 'more';

export const TabBar: React.FC<{ active: TabKey }> = ({ active }) => {
  return (
    <div className="tabwrap hide-on-desktop">
      <nav className="tabbar" aria-label="Main navigation">
        <Link className={`tab ${active === 'home' ? 'on' : ''}`} to="/dashboard">
          <DashboardGridIcon className="ic lg" />
          Home
        </Link>
        <Link className={`tab ${active === 'tasks' ? 'on' : ''}`} to="/tasks">
          <TasksCircleIcon className="ic lg" />
          Tasks
        </Link>
        <Link className={`tab ai ${active === 'ai' ? 'on' : ''}`} to="/assistant" aria-label="AI Assistant">
          <span className="f">
            <SparklePlusIcon className="ic lg" />
          </span>
        </Link>
        <Link className={`tab ${active === 'calendar' ? 'on' : ''}`} to="/calendar">
          <CalendarIcon className="ic lg" />
          Calendar
        </Link>
        <Link className={`tab ${active === 'more' ? 'on' : ''}`} to="/more">
          <MenuLinesIcon className="ic lg" />
          More
        </Link>
      </nav>
    </div>
  );
};
